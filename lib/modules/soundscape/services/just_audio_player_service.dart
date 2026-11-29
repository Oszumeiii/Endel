import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../domain/entities/soundscape_item.dart';
import '../domain/services/audio_player_service.dart';

/// JustAudio implementation with looping playback, background service, safe loudness boost,
/// and cancellable fades supporting both MP3 and M4A files seamlessly.
class JustAudioPlayerService implements AudioPlayerService {
  JustAudioPlayerService({
    AudioPlayer? player,
    AndroidLoudnessEnhancer? loudnessEnhancer,
    double targetGainDb = defaultTargetGainDb,
  })  : _targetGainDb = targetGainDb.clamp(0.0, maxSafeTargetGainDb).toDouble(),
        _loudnessEnhancer = loudnessEnhancer ?? AndroidLoudnessEnhancer(),
        _player = player ??
            _createPlayerWithBoost(
              loudnessEnhancer ?? AndroidLoudnessEnhancer(),
              targetGainDb.clamp(0.0, maxSafeTargetGainDb).toDouble(),
            ) {
    _initStreams();
    _applyAudioBoost();
  }

  /// Gentle Android loudness boost (+3.5 dB) to lift quiet ambient tracks on
  /// mobile speakers without triggering limiter clipping or compressor pumping
  /// that distorts audio and ducks quieter frequencies.
  static const double defaultTargetGainDb = 3.5;

  /// Upper bound for safe loudness boost to preserve original track dynamics.
  static const double maxSafeTargetGainDb = 6.0;

  /// Unity gain (1.0) prevents digital overdrive/clipping in the audio mixer.
  static const double _maxPlayerVolume = 1.0;

  static AudioPlayer _createPlayerWithBoost(
    AndroidLoudnessEnhancer loudnessEnhancer,
    double targetGainDb,
  ) {
    final shouldBoost = targetGainDb > 0.0;
    unawaited(loudnessEnhancer.setTargetGain(targetGainDb));
    unawaited(loudnessEnhancer.setEnabled(shouldBoost));

    return AudioPlayer(
      audioPipeline: AudioPipeline(
        androidAudioEffects: [loudnessEnhancer],
      ),
      handleAudioSessionActivation: true,
      androidApplyAudioAttributes: true,
    );
  }

  final double _targetGainDb;
  final AndroidLoudnessEnhancer _loudnessEnhancer;
  final AudioPlayer _player;
  final StreamController<AudioEngineStatus> _statusController =
      StreamController<AudioEngineStatus>.broadcast();

  AudioEngineStatus _currentStatus = AudioEngineStatus.idle;
  StreamSubscription? _playerStateSubscription;
  String? _loadedSoundscapeId;
  int _fadeGeneration = 0;
  bool _errorLatched = false;

  Future<void> _applyAudioBoost() async {
    try {
      final shouldBoost = _targetGainDb > 0.0;
      await _loudnessEnhancer.setEnabled(shouldBoost);
      await _loudnessEnhancer.setTargetGain(_targetGainDb);
    } catch (e) {
      debugPrint('[JustAudioPlayerService] Loudness enhancer activation error: $e');
    }
  }

  void _initStreams() {
    _playerStateSubscription = _player.playerStateStream.listen(
      (state) {
        if (_errorLatched) return;
        if (state.processingState == ProcessingState.loading ||
            state.processingState == ProcessingState.buffering) {
          _updateStatus(AudioEngineStatus.loading);
        } else if (state.playing) {
          _updateStatus(AudioEngineStatus.playing);
        } else if (state.processingState == ProcessingState.idle) {
          _updateStatus(AudioEngineStatus.idle);
        } else {
          _updateStatus(AudioEngineStatus.paused);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('[JustAudioPlayerService] Player stream failed: $error');
        _updateStatus(AudioEngineStatus.error);
      },
    );
  }

  void _updateStatus(AudioEngineStatus status) {
    if (status == AudioEngineStatus.error) {
      _errorLatched = true;
    } else if (_errorLatched && status != AudioEngineStatus.loading) {
      return;
    } else if (status == AudioEngineStatus.loading) {
      _errorLatched = false;
    }
    if (_currentStatus == status || _statusController.isClosed) return;
    _currentStatus = status;
    _statusController.add(status);
  }

  @override
  Stream<AudioEngineStatus> get statusStream => _statusController.stream;

  @override
  Stream<Duration> get positionStream => _player.positionStream;

  @override
  Stream<double> get volumeStream => _player.volumeStream;

  @override
  AudioEngineStatus get currentStatus => _currentStatus;

  @override
  Future<void> playSoundscape(
    SoundscapeItem soundscape, {
    Duration fadeInDuration = const Duration(milliseconds: 1500),
  }) async {
    _cancelFade();
    _errorLatched = false;
    _updateStatus(AudioEngineStatus.loading);

    try {
      if (soundscape.audioPath.toLowerCase().endsWith('.wav')) {
        throw UnsupportedError(
          'WAV playback is no longer supported. Use MP3 or M4A instead: ${soundscape.audioPath}',
        );
      }

      if (_player.playing) {
        await _fadeVolume(
          from: _player.volume,
          to: 0,
          duration: const Duration(milliseconds: 350),
        );
      }
      await _player.stop();

      final mediaItem = MediaItem(
        id: soundscape.id,
        album: soundscape.category.label,
        title: soundscape.title,
        artist: soundscape.subtitle,
      );

      final AudioSource audioSource;
      if (soundscape.isRemote) {
        audioSource = AudioSource.uri(Uri.parse(soundscape.audioPath), tag: mediaItem);
      } else {
        // Hỗ trợ mượt mà cả mp3 lẫn m4a, tự động encode ký tự đặc biệt nếu có
        final safeUri = Uri.parse(Uri.encodeFull('asset:///${soundscape.audioPath}'));
        audioSource = AudioSource.uri(safeUri, tag: mediaItem);
      }

      await _player.setAudioSource(audioSource);
      _loadedSoundscapeId = soundscape.id;
      await _player.setLoopMode(LoopMode.one);
      await _player.setVolume(0);
      _startPlayer();
      _updateStatus(AudioEngineStatus.playing);
      _fadeVolumeInBackground(fadeInDuration);
      unawaited(_applyAudioBoost());
    } catch (error, stackTrace) {
      debugPrint(
        '[JustAudioPlayerService] Failed to load or play soundscape: '
        '$error\n$stackTrace',
      );
      _loadedSoundscapeId = null;
      _updateStatus(AudioEngineStatus.error);
      rethrow;
    }
  }

  void _startPlayer() {
    unawaited(
      _player.play().catchError((Object error, StackTrace stackTrace) {
        if (error is PlayerInterruptedException) return;
        debugPrint('[JustAudioPlayerService] Playback failed: $error');
        _updateStatus(AudioEngineStatus.error);
      }),
    );
  }

  void _fadeVolumeInBackground(Duration duration) {
    unawaited(
      _fadeVolume(from: _player.volume, to: _maxPlayerVolume, duration: duration).catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        debugPrint(
          '[JustAudioPlayerService] Fade-in failed: $error\n$stackTrace',
        );
        _updateStatus(AudioEngineStatus.error);
      }),
    );
  }

  @override
  Future<void> pause() async {
    _cancelFade();
    _errorLatched = false;
    try {
      if (_player.playing) {
        await _fadeVolume(
          from: _player.volume,
          to: 0,
          duration: const Duration(milliseconds: 400),
        );
      }
      await _player.pause();
      await _player.setVolume(_maxPlayerVolume);
      _updateStatus(AudioEngineStatus.paused);
    } catch (error, stackTrace) {
      debugPrint('[JustAudioPlayerService] Pause failed: $error\n$stackTrace');
      _updateStatus(AudioEngineStatus.error);
      rethrow;
    }
  }

  @override
  Future<void> resume() async {
    if (_loadedSoundscapeId == null) {
      throw StateError('Cannot resume before a soundscape has been loaded.');
    }

    _cancelFade();
    _errorLatched = false;
    try {
      await _player.setVolume(0);
      _startPlayer();
      _updateStatus(AudioEngineStatus.playing);
      _fadeVolumeInBackground(const Duration(milliseconds: 600));
      unawaited(_applyAudioBoost());
    } catch (error, stackTrace) {
      debugPrint('[JustAudioPlayerService] Resume failed: $error\n$stackTrace');
      _updateStatus(AudioEngineStatus.error);
      rethrow;
    }
  }

  @override
  Future<void> fadeOut({required Duration duration}) async {
    if (!_player.playing) return;
    await _fadeVolume(from: _player.volume, to: 0, duration: duration);
  }

  @override
  Future<void> stop({
    Duration fadeOutDuration = const Duration(milliseconds: 1000),
  }) async {
    _cancelFade();
    _errorLatched = false;
    try {
      if (_player.playing) {
        await _fadeVolume(
          from: _player.volume,
          to: 0,
          duration: fadeOutDuration,
        );
      }
      await _player.stop();
      await _player.seek(Duration.zero);
      _loadedSoundscapeId = null;
      _updateStatus(AudioEngineStatus.idle);
    } catch (error, stackTrace) {
      debugPrint('[JustAudioPlayerService] Stop failed: $error\n$stackTrace');
      _updateStatus(AudioEngineStatus.error);
      rethrow;
    }
  }

  @override
  Future<void> setVolume(double volume) async {
    _cancelFade();
    final target = (volume * _maxPlayerVolume).clamp(0.0, _maxPlayerVolume);
    await _player.setVolume(target.toDouble());
  }

  void _cancelFade() {
    _fadeGeneration++;
  }

  /// Tối ưu tần suất gọi MethodChannel (stepInterval = 100ms) để không gây nghẽn UI/Bridge.
  Future<void> _fadeVolume({
    required double from,
    required double to,
    required Duration duration,
  }) async {
    final generation = ++_fadeGeneration;
    if (duration <= Duration.zero) {
      await _player.setVolume(to.clamp(0.0, _maxPlayerVolume).toDouble());
      return;
    }

    const stepInterval = Duration(milliseconds: 100);
    final steps = (duration.inMilliseconds ~/ stepInterval.inMilliseconds)
        .clamp(1, 150);
    final delay = Duration(milliseconds: duration.inMilliseconds ~/ steps);

    for (var step = 1; step <= steps; step++) {
      await Future<void>.delayed(delay);
      if (generation != _fadeGeneration) return;
      final progress = step / steps;
      final volume = from + ((to - from) * progress);
      await _player.setVolume(volume.clamp(0.0, _maxPlayerVolume).toDouble());
    }
  }

  @override
  Future<void> dispose() async {
    _cancelFade();
    await _playerStateSubscription?.cancel();
    await _player.dispose();
    await _statusController.close();
  }
}
