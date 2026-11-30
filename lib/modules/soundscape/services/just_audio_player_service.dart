import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../domain/entities/soundscape_item.dart';
import '../domain/entities/tune_sound_config.dart';
import '../domain/services/audio_player_service.dart';

/// JustAudio implementation with looping playback, background service, safe loudness boost,
/// multi-layer real-time Tune Sound stem mixer, and cancellable fades supporting MP3 and M4A.
class JustAudioPlayerService implements AudioPlayerService {
  JustAudioPlayerService({
    AudioPlayer? player,
    AudioPlayer? texturePlayer,
    AudioPlayer? energyPlayer,
    AndroidLoudnessEnhancer? loudnessEnhancer,
    AndroidEqualizer? equalizer,
    double targetGainDb = defaultTargetGainDb,
  }) : _targetGainDb = targetGainDb.clamp(0.0, maxSafeTargetGainDb).toDouble(),
       _loudnessEnhancer = loudnessEnhancer ?? AndroidLoudnessEnhancer(),
       _equalizer = equalizer ?? AndroidEqualizer(),
       _texturePlayer =
           texturePlayer ?? AudioPlayer(handleAudioSessionActivation: false),
       _energyPlayer =
           energyPlayer ?? AudioPlayer(handleAudioSessionActivation: false),
       _player =
           player ??
           _createPlayerWithEffects(
             loudnessEnhancer ?? AndroidLoudnessEnhancer(),
             equalizer ?? AndroidEqualizer(),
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

  static AudioPlayer _createPlayerWithEffects(
    AndroidLoudnessEnhancer loudnessEnhancer,
    AndroidEqualizer equalizer,
    double targetGainDb,
  ) {
    final shouldBoost = targetGainDb > 0.0;
    unawaited(loudnessEnhancer.setTargetGain(targetGainDb));
    unawaited(loudnessEnhancer.setEnabled(shouldBoost));
    unawaited(equalizer.setEnabled(true));

    return AudioPlayer(
      audioPipeline: AudioPipeline(
        androidAudioEffects: [loudnessEnhancer, equalizer],
      ),
      handleAudioSessionActivation: true,
      androidApplyAudioAttributes: true,
    );
  }

  final double _targetGainDb;
  final AndroidLoudnessEnhancer _loudnessEnhancer;
  final AndroidEqualizer _equalizer;
  final AudioPlayer _player;
  final AudioPlayer _texturePlayer;
  final AudioPlayer _energyPlayer;
  final StreamController<AudioEngineStatus> _statusController =
      StreamController<AudioEngineStatus>.broadcast();

  AudioEngineStatus _currentStatus = AudioEngineStatus.idle;
  StreamSubscription? _playerStateSubscription;
  String? _loadedSoundscapeId;
  List<SoundscapeItem> _stemCandidates = const [];
  TuneAudioParams _currentTuneParams = TuneAudioParams.neutral;
  double _masterVolumeScale = 1.0;
  bool _hasTextureStemLoaded = false;
  bool _hasEnergyStemLoaded = false;
  bool _isApplyingTune = false;
  TuneAudioParams? _queuedTuneParams;
  double _lastAppliedCoreVol = -1.0;
  double _lastAppliedTextureVol = -1.0;
  double _lastAppliedEnergyVol = -1.0;
  double _lastAppliedBoostDb = -1.0;
  double _lastAppliedSpeed = -1.0;
  double _lastAppliedPitch = -1.0;
  double _lastAppliedEqLow = double.nan;
  double _lastAppliedEqMid = double.nan;
  double _lastAppliedEqHigh = double.nan;
  AndroidEqualizerParameters? _eqParams;
  bool _eqParamsRequested = false;
  int _fadeGeneration = 0;
  bool _errorLatched = false;

  /// Current real-time mixer parameters applied to the audio engine.
  TuneAudioParams get currentTuneParams => _currentTuneParams;

  double get _targetCoreVolume =>
      (_currentTuneParams.masterGain *
              _currentTuneParams.coreGain *
              _masterVolumeScale)
          .clamp(0.0, _maxPlayerVolume)
          .toDouble();

  double get _targetTextureVolume =>
      (_currentTuneParams.masterGain *
              _currentTuneParams.textureGain *
              0.95 *
              _masterVolumeScale)
          .clamp(0.0, _maxPlayerVolume)
          .toDouble();

  double get _targetEnergyVolume =>
      (_currentTuneParams.masterGain *
              _currentTuneParams.energyGain *
              0.95 *
              _masterVolumeScale)
          .clamp(0.0, _maxPlayerVolume)
          .toDouble();

  Future<void> _applyAudioBoost([double? overrideGainDb]) async {
    try {
      final gainDb = (overrideGainDb ?? _currentTuneParams.loudnessBoostDb)
          .clamp(0.0, maxSafeTargetGainDb)
          .toDouble();
      final shouldBoost = gainDb > 0.05;
      await _loudnessEnhancer.setEnabled(shouldBoost);
      if (shouldBoost) {
        await _loudnessEnhancer.setTargetGain(gainDb);
      }
    } catch (e) {
      debugPrint('[JustAudioPlayerService] Loudness enhancer activation error: $e');
    }
  }

  Future<void> _applyEqualizer(TuneAudioParams params) async {
    try {
      await _equalizer.setEnabled(true);
      if (_eqParams == null) {
        if (!_eqParamsRequested) {
          _eqParamsRequested = true;
          unawaited(
            _equalizer.parameters.then((eqParams) {
              _eqParams = eqParams;
              unawaited(_applyEqualizerBands(eqParams, _currentTuneParams));
            }).catchError((Object e) {
              debugPrint('[JustAudioPlayerService] Equalizer params error: $e');
            }),
          );
        }
        return;
      }
      await _applyEqualizerBands(_eqParams!, params);
    } catch (e) {
      debugPrint('[JustAudioPlayerService] Equalizer error: $e');
    }
  }

  Future<void> _applyEqualizerBands(
    AndroidEqualizerParameters eqParams,
    TuneAudioParams params,
  ) async {
    final minDb = eqParams.minDecibels;
    final maxDb = eqParams.maxDecibels;
    for (final band in eqParams.bands) {
      final freq = band.centerFrequency;
      final double targetDb;
      if (freq < 300.0) {
        targetDb = params.eqLowDb;
      } else if (freq < 2500.0) {
        targetDb = params.eqMidDb;
      } else {
        targetDb = params.eqHighDb;
      }
      await band.setGain(targetDb.clamp(minDb, maxDb).toDouble());
    }
  }

  Future<void> _applySpeedAndPitch(TuneAudioParams params) async {
    final speed = params.playbackSpeed.clamp(0.80, 1.15).toDouble();
    final pitch = params.pitch.clamp(0.95, 1.05).toDouble();

    if ((speed - _lastAppliedSpeed).abs() >= 0.005) {
      _lastAppliedSpeed = speed;
      await _player.setSpeed(speed).catchError((_) {});
      if (_hasTextureStemLoaded) {
        unawaited(_texturePlayer.setSpeed(speed).catchError((_) {}));
      }
      if (_hasEnergyStemLoaded) {
        unawaited(_energyPlayer.setSpeed(speed).catchError((_) {}));
      }
    }

    if ((pitch - _lastAppliedPitch).abs() >= 0.003) {
      _lastAppliedPitch = pitch;
      await _player.setPitch(pitch).catchError((_) {});
      if (_hasTextureStemLoaded) {
        unawaited(_texturePlayer.setPitch(pitch).catchError((_) {}));
      }
      if (_hasEnergyStemLoaded) {
        unawaited(_energyPlayer.setPitch(pitch).catchError((_) {}));
      }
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
      _masterVolumeScale = 1.0;
      _startPlayer();
      _updateStatus(AudioEngineStatus.playing);
      _fadeVolumeInBackground(fadeInDuration);
      unawaited(_prepareAndStartStems(soundscape));
      unawaited(_applyAudioBoost());
      unawaited(_applyEqualizer(_currentTuneParams));
      unawaited(_applySpeedAndPitch(_currentTuneParams));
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
      _fadeVolume(
        from: _player.volume,
        to: _targetCoreVolume,
        duration: duration,
      ).catchError((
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

  Future<void> _prepareAndStartStems(SoundscapeItem primary) async {
    final auxiliary = _stemCandidates
        .where((item) => item.id != primary.id && item.audioPath.isNotEmpty)
        .toList();

    _hasTextureStemLoaded = false;
    _hasEnergyStemLoaded = false;

    if (auxiliary.isNotEmpty) {
      _hasTextureStemLoaded = await _loadAndPlayStem(
        _texturePlayer,
        auxiliary.first,
        _targetTextureVolume,
      );
    } else {
      await _safeStopStem(_texturePlayer);
    }

    if (auxiliary.length > 1) {
      _hasEnergyStemLoaded = await _loadAndPlayStem(
        _energyPlayer,
        auxiliary[1],
        _targetEnergyVolume,
      );
    } else {
      await _safeStopStem(_energyPlayer);
    }
  }

  Future<bool> _loadAndPlayStem(
    AudioPlayer stemPlayer,
    SoundscapeItem stem,
    double initialVolume,
  ) async {
    try {
      await stemPlayer.stop();
      final source = stem.isRemote
          ? AudioSource.uri(Uri.parse(stem.audioPath))
          : AudioSource.uri(
              Uri.parse(Uri.encodeFull('asset:///${stem.audioPath}')),
            );
      await stemPlayer.setAudioSource(source);
      await stemPlayer.setLoopMode(LoopMode.one);
      await stemPlayer.setVolume(initialVolume);
      unawaited(stemPlayer.setSpeed(_currentTuneParams.playbackSpeed).catchError((_) {}));
      unawaited(stemPlayer.setPitch(_currentTuneParams.pitch).catchError((_) {}));
      unawaited(stemPlayer.play().catchError((Object _) {}));
      return true;
    } catch (e) {
      debugPrint('[JustAudioPlayerService] Stem load skipped (${stem.id}): $e');
      return false;
    }
  }

  Future<void> _safeStopStem(AudioPlayer stemPlayer) async {
    try {
      await stemPlayer.stop();
    } catch (_) {}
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
      if (_hasTextureStemLoaded) unawaited(_texturePlayer.pause().catchError((_) {}));
      if (_hasEnergyStemLoaded) unawaited(_energyPlayer.pause().catchError((_) {}));
      await _player.setVolume(_targetCoreVolume);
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
      if (_hasTextureStemLoaded) {
        await _texturePlayer.setVolume(_targetTextureVolume);
        unawaited(_texturePlayer.play().catchError((_) {}));
      }
      if (_hasEnergyStemLoaded) {
        await _energyPlayer.setVolume(_targetEnergyVolume);
        unawaited(_energyPlayer.play().catchError((_) {}));
      }
      _updateStatus(AudioEngineStatus.playing);
      _fadeVolumeInBackground(const Duration(milliseconds: 600));
      unawaited(_applyAudioBoost());
      unawaited(_applyEqualizer(_currentTuneParams));
      unawaited(_applySpeedAndPitch(_currentTuneParams));
    } catch (error, stackTrace) {
      debugPrint('[JustAudioPlayerService] Resume failed: $error\n$stackTrace');
      _updateStatus(AudioEngineStatus.error);
      rethrow;
    }
  }

  @override
  Future<void> fadeOut({required Duration duration}) async {
    if (!_player.playing) return;
    if (_hasTextureStemLoaded) {
      unawaited(_texturePlayer.setVolume(0).catchError((_) {}));
    }
    if (_hasEnergyStemLoaded) {
      unawaited(_energyPlayer.setVolume(0).catchError((_) {}));
    }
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
      await _safeStopStem(_texturePlayer);
      await _safeStopStem(_energyPlayer);
      _hasTextureStemLoaded = false;
      _hasEnergyStemLoaded = false;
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
    _masterVolumeScale = volume.clamp(0.0, _maxPlayerVolume).toDouble();
    await _player.setVolume(_targetCoreVolume);
    if (_hasTextureStemLoaded) {
      unawaited(_texturePlayer.setVolume(_targetTextureVolume).catchError((_) {}));
    }
    if (_hasEnergyStemLoaded) {
      unawaited(_energyPlayer.setVolume(_targetEnergyVolume).catchError((_) {}));
    }
  }

  @override
  Future<void> configureStems(List<SoundscapeItem> stemCandidates) async {
    _stemCandidates = List<SoundscapeItem>.unmodifiable(stemCandidates);
  }

  @override
  Future<void> applyTuneParams(TuneAudioParams params) async {
    _currentTuneParams = params;
    if (_isApplyingTune) {
      _queuedTuneParams = params;
      return;
    }

    _isApplyingTune = true;
    try {
      TuneAudioParams? next = params;
      while (next != null) {
        _queuedTuneParams = null;
        await _applyTuneParamsInternal(next);
        next = _queuedTuneParams;
      }
    } finally {
      _isApplyingTune = false;
    }
  }

  Future<void> _applyTuneParamsInternal(TuneAudioParams params) async {
    _currentTuneParams = params;
    _cancelFade();

    if (_loadedSoundscapeId != null &&
        _currentStatus == AudioEngineStatus.playing) {
      final coreVol = _targetCoreVolume;
      if ((coreVol - _lastAppliedCoreVol).abs() >= 0.004) {
        _lastAppliedCoreVol = coreVol;
        await _player.setVolume(coreVol).catchError((_) {});
      }

      if (_hasTextureStemLoaded) {
        final texVol = _targetTextureVolume;
        if ((texVol - _lastAppliedTextureVol).abs() >= 0.004) {
          _lastAppliedTextureVol = texVol;
          await _texturePlayer.setVolume(texVol).catchError((_) {});
        }
      }

      if (_hasEnergyStemLoaded) {
        final energyVol = _targetEnergyVolume;
        if ((energyVol - _lastAppliedEnergyVol).abs() >= 0.004) {
          _lastAppliedEnergyVol = energyVol;
          await _energyPlayer.setVolume(energyVol).catchError((_) {});
        }
      }
    }

    if ((params.loudnessBoostDb - _lastAppliedBoostDb).abs() >= 0.05) {
      _lastAppliedBoostDb = params.loudnessBoostDb;
      await _applyAudioBoost(params.loudnessBoostDb);
    }

    final eqChanged = _lastAppliedEqLow.isNaN ||
        (params.eqLowDb - _lastAppliedEqLow).abs() >= 0.15 ||
        (params.eqMidDb - _lastAppliedEqMid).abs() >= 0.15 ||
        (params.eqHighDb - _lastAppliedEqHigh).abs() >= 0.15;
    if (eqChanged) {
      _lastAppliedEqLow = params.eqLowDb;
      _lastAppliedEqMid = params.eqMidDb;
      _lastAppliedEqHigh = params.eqHighDb;
      await _applyEqualizer(params);
    }

    if (_loadedSoundscapeId != null &&
        _currentStatus == AudioEngineStatus.playing) {
      await _applySpeedAndPitch(params);
    }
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
    await _texturePlayer.dispose();
    await _energyPlayer.dispose();
    await _statusController.close();
  }
}
