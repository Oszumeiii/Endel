import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rvc_mobile_application/data/local/shared_prefs/storage.dart';

import '../../data/repositories/soundscape_repository_impl.dart';
import '../../domain/entities/pomodoro_session.dart';
import '../../domain/entities/soundscape_item.dart';
import '../../domain/entities/tune_sound_config.dart';
import '../../domain/enums/soundscape_category.dart';
import '../../domain/enums/wave_style.dart';
import '../../domain/repositories/soundscape_repository.dart';
import '../../domain/services/audio_player_service.dart';
import '../../domain/services/tune_sound_mapper.dart';
import '../../services/just_audio_player_service.dart';
import '../../../settings/settings_data.dart';
import '../../../settings/usage/listening_history.dart';
import 'soundscape_state.dart';

class SoundscapeCubit extends Cubit<SoundscapeState> {
  SoundscapeCubit({
    SoundscapeRepository? repository,
    AudioPlayerService? audioService,
    ListeningTracker? listeningTracker,
  }) : _listeningTracker = listeningTracker ?? ListeningTracker(),
       _repository = repository ?? const SoundscapeRepositoryImpl(),
       _audioService = audioService ?? JustAudioPlayerService(),
       super(
         _createInitialState(repository ?? const SoundscapeRepositoryImpl()),
       ) {
    _init();
  }

  static const minimumCustomDuration = Duration(minutes: 5);
  static const maximumCustomDuration = Duration(hours: 8);
  static const _endFadeDuration = Duration(seconds: 15);
  static const _tuneAudioThrottleInterval = Duration(milliseconds: 35);

  final ListeningTracker _listeningTracker;
  final SoundscapeRepository _repository;
  final AudioPlayerService _audioService;

  /// Luồng vị trí audio thực tế phục vụ visualizer đồng bộ hóa nhịp
  Stream<Duration> get audioPositionStream => _audioService.positionStream;

  /// Luồng âm lượng thực tế phục vụ visualizer phản hồi biên độ
  Stream<double> get audioVolumeStream => _audioService.volumeStream;
  final Stopwatch _tickerStopwatch = Stopwatch();

  StreamSubscription<AudioEngineStatus>? _audioStatusSubscription;
  Timer? _tickerTimer;
  Timer? _tuneAudioThrottleTimer;
  TuneAudioParams? _pendingTuneAudioParams;
  Duration _lastTickerElapsed = Duration.zero;
  String? _loadedSoundscapeId;
  bool _isFadingOutAtEnd = false;
  Duration? _standardDuration = const Duration(minutes: 45);
  PomodoroSession? _savedPomodoro;
  bool _isPlaybackTransitionInProgress = false;

  static SoundscapeState _createInitialState(SoundscapeRepository repo) {
    final defaultItem = repo.getDefaultSoundscape();
    final preferences = SettingsData.load();
    final categoryId = preferences.personalize
        ? preferences.goal ?? Storage.soundscapeCategoryId
        : Storage.soundscapeCategoryId;
    final savedCategory = SoundscapeCategory.values.where(
      (category) => category.id == categoryId,
    );
    final preferredCategory = savedCategory.isEmpty
        ? defaultItem.category
        : savedCategory.first;
    final preferredItems = repo.getByCategory(preferredCategory);
    final category = preferredItems.isEmpty
        ? defaultItem.category
        : preferredCategory;
    final items = repo.getByCategory(category);
    final savedTrackId = Storage.soundscapeTrackId(category.id);
    final selectedSoundscape = items.firstWhere(
      (item) => item.id == savedTrackId,
      orElse: () => items.first,
    );
    final savedWaveStyleId = Storage.soundscapeWaveStyleId;
    final manualWaveStyle = WaveStyle.values.where(
      (style) => style.id == savedWaveStyleId,
    );
    final tunePosition = _loadTunePosition(category);
    final duration = Duration(
      minutes: preferences.personalize ? preferences.minutes : 45,
    );
    final pomodoro = category == SoundscapeCategory.pomodoro
        ? const PomodoroSession(variant: PomodoroVariant.traditional)
        : null;
    return SoundscapeState(
      pomodoro: pomodoro,
      selectedSoundscape: selectedSoundscape,
      availableSoundscapes: items,
      selectedCategory: category,
      manualWaveStyle: manualWaveStyle.isEmpty ? null : manualWaveStyle.first,
      tunePosition: tunePosition,
      selectedDuration: pomodoro?.duration ?? duration,
      remainingDuration: pomodoro?.remaining ?? duration,
    );
  }

  static TunePosition _loadTunePosition(SoundscapeCategory category) {
    final savedX = Storage.soundscapeTuneX(category.id);
    final savedY = Storage.soundscapeTuneY(category.id);
    if (savedX != null && savedY != null) {
      return TunePosition.clamped(savedX, savedY);
    }
    return TuneSoundMapper.defaultPositionFor(category);
  }

  void _init() {
    _listeningTracker.setPlaying(
      _audioService.currentStatus == AudioEngineStatus.playing,
    );
    if (_audioService.currentStatus != AudioEngineStatus.idle) {
      emit(state.copyWith(audioStatus: _audioService.currentStatus));
    }
    unawaited(_audioService.configureStems(state.availableSoundscapes));
    unawaited(_audioService.applyTuneParams(state.tuneAudioParams));
    _audioStatusSubscription = _audioService.statusStream.listen(
      _handleAudioStatus,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('[SoundscapeCubit] Audio status stream failed: $error');
        _stopTicker();
        _listeningTracker.setPlaying(false);
        emit(state.copyWith(audioStatus: AudioEngineStatus.error));
      },
    );
  }

  void _handleAudioStatus(AudioEngineStatus status) {
    _listeningTracker.setPlaying(status == AudioEngineStatus.playing);
    emit(state.copyWith(audioStatus: status));
    if (status == AudioEngineStatus.playing) {
      _startTicker();
    } else {
      _stopTicker();
    }
  }

  /// Chọn danh mục âm thanh.
  Future<void> selectCategory(SoundscapeCategory category) async {
    if (state.selectedCategory == category) return;

    final items = _repository.getByCategory(category);
    if (items.isEmpty) return;

    final savedTrackId = Storage.soundscapeTrackId(category.id);
    final selectedTrack = items.firstWhere(
      (item) => item.id == savedTrackId,
      orElse: () => items.first,
    );
    await _selectSoundscape(selectedTrack, items: items);
  }

  /// Chọn một soundscape cụ thể trong danh mục.
  Future<void> selectSoundscape(SoundscapeItem soundscape) async {
    if (state.selectedSoundscape.id == soundscape.id) return;
    await _selectSoundscape(soundscape);
  }

  Future<void> _selectSoundscape(
    SoundscapeItem soundscape, {
    List<SoundscapeItem>? items,
  }) async {
    final wasPlaying = state.isPlaying;
    final categoryChanged = state.selectedCategory != soundscape.category;
    final nextTunePosition = categoryChanged
        ? _loadTunePosition(soundscape.category)
        : state.tunePosition;
    final resolvedItems =
        items ?? _repository.getByCategory(soundscape.category);

    await Storage.setSoundscapeCategoryId(soundscape.category.id);
    await Storage.setSoundscapeTrackId(soundscape.category.id, soundscape.id);
    if (categoryChanged) {
      _tuneAudioThrottleTimer?.cancel();
      _tuneAudioThrottleTimer = null;
      _pendingTuneAudioParams = null;
      _resetTickBaseline();
      if (soundscape.category == SoundscapeCategory.pomodoro) {
        _standardDuration = state.selectedDuration;
        _emitPomodoro(
          _savedPomodoro ??
              const PomodoroSession(variant: PomodoroVariant.traditional),
        );
      } else if (state.pomodoro != null) {
        _savedPomodoro = state.pomodoro;
        emit(
          state.copyWith(
            pomodoro: () => null,
            selectedDuration: () => _standardDuration,
            remainingDuration: () => _standardDuration,
            elapsedDuration: Duration.zero,
          ),
        );
      }
      _isFadingOutAtEnd = false;
    }
    emit(
      state.copyWith(
        selectedSoundscape: soundscape,
        selectedCategory: soundscape.category,
        availableSoundscapes: resolvedItems,
        tunePosition: nextTunePosition,
      ),
    );

    unawaited(_audioService.configureStems(resolvedItems));
    unawaited(
      _audioService.applyTuneParams(
        TuneSoundMapper.mapToAudioParams(soundscape.category, nextTunePosition),
      ),
    );

    if ((wasPlaying || state.isLoading) && !_isPlaybackTransitionInProgress) {
      _isPlaybackTransitionInProgress = true;
      try {
        await _playSelectedSoundscape();
      } finally {
        _isPlaybackTransitionInProgress = false;
      }
    }
  }

  Future<void> togglePlayPause() async {
    if (state.isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  /// Bắt đầu phiên mới hoặc tiếp tục phiên đang tạm dừng.
  Future<void> play() async {
    if (state.isLoading || state.isPlaying || _isPlaybackTransitionInProgress) {
      return;
    }

    _isPlaybackTransitionInProgress = true;
    try {
      _isFadingOutAtEnd = false;
      if (state.remainingDuration != null &&
          state.remainingDuration! <= Duration.zero) {
        emit(
          state.copyWith(
            remainingDuration: () => state.selectedDuration,
            elapsedDuration: Duration.zero,
          ),
        );
      }

      if (state.audioStatus == AudioEngineStatus.paused &&
          _loadedSoundscapeId == state.selectedSoundscape.id) {
        await _runAudioAction(_audioService.resume);
        return;
      }

      await _playSelectedSoundscape();
    } finally {
      _isPlaybackTransitionInProgress = false;
    }
  }

  Future<void> _playSelectedSoundscape() async {
    while (true) {
      final soundscape = state.selectedSoundscape;
      final preferences = SettingsData.load();
      await _runAudioAction(() async {
        await _audioService.setVolume(preferences.volume);
        await _audioService.playSoundscape(
          soundscape,
          fadeInDuration: Duration(
            milliseconds: (preferences.fadeSeconds * 1000).round(),
          ),
        );
      });
      if (state.audioStatus == AudioEngineStatus.error) return;

      _loadedSoundscapeId = soundscape.id;
      if (state.selectedSoundscape.id == soundscape.id) return;
    }
  }

  Future<void> pause() async {
    if (state.audioStatus != AudioEngineStatus.playing ||
        _isPlaybackTransitionInProgress) {
      return;
    }
    _isPlaybackTransitionInProgress = true;
    if (state.pomodoro != null) _tick();
    _stopTicker();
    if (state.remainingDuration != null &&
        state.remainingDuration! <= _endFadeDuration) {
      _isFadingOutAtEnd = false;
    }
    try {
      await _runAudioAction(_audioService.pause);
    } finally {
      _isPlaybackTransitionInProgress = false;
    }
  }

  /// Stops the current session and resets the next play to the start.
  Future<void> stop() async {
    _stopTicker();
    _isFadingOutAtEnd = false;
    await _runAudioAction(
      () => _audioService.stop(fadeOutDuration: Duration.zero),
    );
    _loadedSoundscapeId = null;
    if (state.pomodoro != null) {
      _emitPomodoro(state.pomodoro!.reset());
      return;
    }
    emit(
      state.copyWith(
        remainingDuration: () => state.selectedDuration,
        elapsedDuration: Duration.zero,
      ),
    );
  }

  /// Timer changes restart the countdown from the selection time without
  /// interrupting audio playback.
  void selectDuration(Duration? duration) {
    if (state.selectedCategory == SoundscapeCategory.pomodoro) return;
    if (duration != null &&
        (duration < minimumCustomDuration ||
            duration > maximumCustomDuration)) {
      throw ArgumentError.value(
        duration,
        'duration',
        'Must be between 5 minutes and 8 hours.',
      );
    }

    _resetTickBaseline();
    emit(
      state.copyWith(
        pomodoro: () => null,
        selectedDuration: () => duration,
        remainingDuration: () => duration,
        elapsedDuration: Duration.zero,
      ),
    );
    _isFadingOutAtEnd = false;

    if (state.isPlaying) {
      unawaited(
        _runAudioAction(
          () => _audioService.setVolume(SettingsData.load().volume),
        ),
      );
    }
  }

  void _resetTickBaseline() {
    _lastTickerElapsed = _tickerStopwatch.elapsed;
  }

  void selectPomodoro(PomodoroVariant variant, {int longBreakMinutes = 20}) {
    if (state.selectedCategory != SoundscapeCategory.pomodoro) {
      throw StateError('Select Pomodoro mode before choosing a rhythm.');
    }
    if (longBreakMinutes < 15 || longBreakMinutes > 30) {
      throw ArgumentError.value(longBreakMinutes, 'longBreakMinutes');
    }
    _resetTickBaseline();
    _emitPomodoro(
      PomodoroSession(variant: variant, longBreakMinutes: longBreakMinutes),
    );
    _isFadingOutAtEnd = false;
    if (state.isPlaying) {
      unawaited(
        _runAudioAction(
          () => _audioService.setVolume(SettingsData.load().volume),
        ),
      );
    }
  }

  void resetTimer() {
    final session = state.pomodoro;
    if (session == null) {
      selectDuration(state.selectedDuration);
    } else {
      selectPomodoro(
        session.variant,
        longBreakMinutes: session.longBreakMinutes,
      );
    }
  }

  void finishFlowWork() {
    if (state.pomodoro?.isFlowWork != true || state.isLoading) return;
    if (state.isPlaying) _tick();
    _emitPomodoro(state.pomodoro!.finishFlowWork());
    _resetTickBaseline();
  }

  void _emitPomodoro(PomodoroSession session) {
    emit(
      state.copyWith(
        pomodoro: () => session,
        selectedDuration: () => session.duration,
        remainingDuration: () => session.remaining,
        elapsedDuration: session.elapsed,
      ),
    );
  }

  void toggleControlsVisibility() {
    emit(state.copyWith(isControlsVisible: !state.isControlsVisible));
  }

  /// Thiết lập kiểu ảnh động thủ công. Truyền null để tự động chọn theo track (Auto).
  Future<void> setManualWaveStyle(WaveStyle? waveStyle) async {
    await Storage.setSoundscapeWaveStyleId(waveStyle?.id);
    emit(state.copyWith(manualWaveStyle: () => waveStyle));
  }

  /// Cập nhật tọa độ puck Tune Sound theo thời gian thực.
  ///
  /// - Cập nhật state & visual ngay lập tức (60/120 FPS).
  /// - Throttle & coalesce tham số gửi xuống [AudioPlayerService] mỗi 65ms
  ///   để tránh nghẽn MethodChannel gây giật âm/lag khi kéo nhanh.
  /// - Khi [persist] = true (khi thả tay hoặc thoát), flush ngay và lưu theo mode.
  Future<void> updateTunePosition(
    TunePosition position, {
    bool persist = false,
  }) async {
    final clamped = TunePosition.clamped(position.x, position.y);
    emit(state.copyWith(tunePosition: clamped));
    final params = TuneSoundMapper.mapToAudioParams(
      state.selectedCategory,
      clamped,
    );

    if (persist) {
      _tuneAudioThrottleTimer?.cancel();
      _tuneAudioThrottleTimer = null;
      _pendingTuneAudioParams = null;
      unawaited(_audioService.applyTuneParams(params));
      await Storage.setSoundscapeTunePosition(
        state.selectedCategory.id,
        clamped.x,
        clamped.y,
      );
      return;
    }

    _pendingTuneAudioParams = params;
    if (_tuneAudioThrottleTimer == null) {
      unawaited(_audioService.applyTuneParams(params));
      _pendingTuneAudioParams = null;
      _tuneAudioThrottleTimer = Timer(
        _tuneAudioThrottleInterval,
        _flushTuneAudio,
      );
    }
  }

  void _flushTuneAudio() {
    _tuneAudioThrottleTimer = null;
    final pending = _pendingTuneAudioParams;
    _pendingTuneAudioParams = null;
    if (pending != null) {
      unawaited(_audioService.applyTuneParams(pending));
      _tuneAudioThrottleTimer = Timer(
        _tuneAudioThrottleInterval,
        _flushTuneAudio,
      );
    }
  }

  /// Đặt lại vị trí Tune Sound về mặc định tối ưu của mode hiện tại.
  Future<void> resetTunePosition() async {
    final defaultPos = TuneSoundMapper.defaultPositionFor(
      state.selectedCategory,
    );
    await updateTunePosition(defaultPos, persist: true);
  }

  void _startTicker() {
    if (_tickerTimer != null) return;
    _tickerStopwatch
      ..reset()
      ..start();
    _lastTickerElapsed = Duration.zero;
    _tickerTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      _tick();
    });
  }

  void _stopTicker() {
    _tickerTimer?.cancel();
    _tickerTimer = null;
    _tickerStopwatch.stop();
  }

  void _tick() {
    final elapsed = _tickerStopwatch.elapsed;
    final delta = elapsed - _lastTickerElapsed;
    if (delta <= Duration.zero) return;
    _lastTickerElapsed = elapsed;

    if (state.pomodoro != null) {
      _emitPomodoro(state.pomodoro!.advance(delta));
      return;
    }

    final newElapsed = state.elapsedDuration + delta;
    if (state.isEndless) {
      emit(state.copyWith(elapsedDuration: newElapsed));
      return;
    }

    final currentRemaining = state.remainingDuration ?? Duration.zero;
    final newRemaining = currentRemaining - delta;
    if (newRemaining <= Duration.zero) {
      _stopTicker();
      emit(
        state.copyWith(
          remainingDuration: () => Duration.zero,
          elapsedDuration: state.selectedDuration ?? newElapsed,
        ),
      );
      unawaited(_finishSession());
      return;
    }

    emit(
      state.copyWith(
        remainingDuration: () => newRemaining,
        elapsedDuration: newElapsed,
      ),
    );

    if (newRemaining <= _endFadeDuration && !_isFadingOutAtEnd) {
      _isFadingOutAtEnd = true;
      unawaited(
        _runAudioAction(() => _audioService.fadeOut(duration: newRemaining)),
      );
    }
  }

  Future<void> _finishSession() async {
    await _runAudioAction(
      () => _audioService.stop(fadeOutDuration: Duration.zero),
    );
    _loadedSoundscapeId = null;
    _isFadingOutAtEnd = false;
  }

  Future<void> _runAudioAction(Future<void> Function() action) async {
    try {
      await action();
    } catch (error, stackTrace) {
      debugPrint('[SoundscapeCubit] Audio action failed: $error\n$stackTrace');
      _stopTicker();
      _listeningTracker.setPlaying(false);
      emit(state.copyWith(audioStatus: AudioEngineStatus.error));
    }
  }

  @override
  Future<void> close() async {
    _stopTicker();
    _tuneAudioThrottleTimer?.cancel();
    _tuneAudioThrottleTimer = null;
    await _audioStatusSubscription?.cancel();
    await _listeningTracker.close();
    await _audioService.dispose();
    return super.close();
  }
}
