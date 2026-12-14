import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../domain/entities/soundscape_item.dart';
import '../domain/entities/tune_sound_config.dart';
import '../domain/services/audio_player_service.dart';

/// JustAudio implementation with looping playback, background service, safe loudness boost,
/// multi-layer real-time Tune Sound stem mixer with exponential parameter smoothing,
/// headroom-safe gain staging, and cancellable fades supporting MP3 and M4A.
class JustAudioPlayerService implements AudioPlayerService {
  factory JustAudioPlayerService({
    AudioPlayer? player,
    AudioPlayer? texturePlayer,
    AudioPlayer? energyPlayer,
    AndroidLoudnessEnhancer? loudnessEnhancer,
    AndroidEqualizer? equalizer,
    double targetGainDb = defaultTargetGainDb,
  }) {
    final boost = loudnessEnhancer ?? AndroidLoudnessEnhancer();
    final eq = equalizer ?? AndroidEqualizer();
    final gain = targetGainDb.clamp(0.0, maxSafeTargetGainDb).toDouble();
    return JustAudioPlayerService._(
      player ?? _createPlayerWithEffects(boost, eq, gain),
      texturePlayer,
      energyPlayer,
      boost,
      eq,
      gain,
    );
  }

  JustAudioPlayerService._(
    this._player,
    this._texturePlayer,
    this._energyPlayer,
    this._loudnessEnhancer,
    this._equalizer,
    this._targetGainDb,
  ) : _usesAndroidAudioEffects = _supportsAndroidAudioEffects(
        defaultTargetPlatform,
        isWeb: kIsWeb,
      ) {
    _initStreams();
    _initEffects();
  }

  /// Gentle Android loudness boost (+3.5 dB) to lift quiet ambient tracks on
  /// mobile speakers without triggering limiter clipping or compressor pumping
  /// that distorts audio and ducks quieter frequencies.
  static const double defaultTargetGainDb = 3.5;

  /// Upper bound for safe loudness boost to preserve original track dynamics.
  static const double maxSafeTargetGainDb = 3.5;

  /// Upper bound for positive EQ band boost so biquad filters never clip hot stems.
  static const double _maxSafeEqBoostDb = 3.5;

  /// Combined multi-stem linear amplitude ceiling to prevent mixer/DAC clipping.
  static const double _multiStemHeadroomCeiling = 1.05;

  /// Unity gain (1.0) prevents digital overdrive/clipping in the audio mixer.
  static const double _maxPlayerVolume = 1.0;

  /// Ramp tick interval (~33 Hz) for silky volume & EQ interpolation.
  static const Duration _tuneRampInterval = Duration(milliseconds: 30);

  /// Exponential smoothing factor per ramp tick (~180ms settle time).
  static const double _tuneRampAlpha = 0.22;

  /// Debounce before applying subtle tempo changes so Sonic time-stretcher
  /// never smears transients or drifts stems out of sync while dragging.
  static const Duration _speedSettleDelay = Duration(milliseconds: 240);

  static bool _supportsAndroidAudioEffects(
    TargetPlatform platform, {
    required bool isWeb,
  }) => !isWeb && platform == TargetPlatform.android;

  @visibleForTesting
  static AudioPipeline audioPipelineForPlatform({
    required TargetPlatform platform,
    required bool isWeb,
    required AndroidLoudnessEnhancer loudnessEnhancer,
    required AndroidEqualizer equalizer,
  }) => AudioPipeline(
    androidAudioEffects: _supportsAndroidAudioEffects(platform, isWeb: isWeb)
        ? [loudnessEnhancer, equalizer]
        : const [],
  );

  static AudioPlayer _createPlayerWithEffects(
    AndroidLoudnessEnhancer loudnessEnhancer,
    AndroidEqualizer equalizer,
    double targetGainDb,
  ) {
    final useAndroidAudioEffects = _supportsAndroidAudioEffects(
      defaultTargetPlatform,
      isWeb: kIsWeb,
    );
    if (useAndroidAudioEffects) {
      unawaited(
        loudnessEnhancer.setTargetGain(
          targetGainDb.clamp(0.0, maxSafeTargetGainDb).toDouble(),
        ),
      );
      unawaited(loudnessEnhancer.setEnabled(true));
      unawaited(equalizer.setEnabled(true));
    }

    return AudioPlayer(
      audioPipeline: audioPipelineForPlatform(
        platform: defaultTargetPlatform,
        isWeb: kIsWeb,
        loudnessEnhancer: loudnessEnhancer,
        equalizer: equalizer,
      ),
      handleAudioSessionActivation: true,
      androidApplyAudioAttributes: true,
    );
  }

  final double _targetGainDb;
  final bool _usesAndroidAudioEffects;
  final AndroidLoudnessEnhancer _loudnessEnhancer;
  final AndroidEqualizer _equalizer;
  final AudioPlayer _player;
  // just_audio_background supports one player. Auxiliary players may only be
  // injected by hosts using a background backend that supports mixing.
  final AudioPlayer? _texturePlayer;
  final AudioPlayer? _energyPlayer;
  final StreamController<AudioEngineStatus> _statusController =
      StreamController<AudioEngineStatus>.broadcast();

  AudioEngineStatus _currentStatus = AudioEngineStatus.idle;
  StreamSubscription? _playerStateSubscription;
  String? _loadedSoundscapeId;
  List<SoundscapeItem> _stemCandidates = const [];
  TuneAudioParams _currentTuneParams = TuneAudioParams.neutral;
  TuneAudioParams _smoothedTuneParams = TuneAudioParams.neutral;
  double _masterVolumeScale = 1.0;
  bool _hasTextureStemLoaded = false;
  bool _hasEnergyStemLoaded = false;
  bool _isApplyingTuneStep = false;
  Timer? _tuneRampTimer;
  Timer? _speedSettleTimer;
  double _lastAppliedCoreVol = -1.0;
  double _lastAppliedTextureVol = -1.0;
  double _lastAppliedEnergyVol = -1.0;
  double _lastAppliedBoostDb = -1.0;
  double _lastAppliedSpeed = -1.0;
  double _lastAppliedEqLow = double.nan;
  double _lastAppliedEqMid = double.nan;
  double _lastAppliedEqHigh = double.nan;
  final Map<int, double> _lastAppliedBandGains = <int, double>{};
  AndroidEqualizerParameters? _eqParams;
  bool _eqParamsRequested = false;
  bool _effectsInitialized = false;
  bool _isFading = false;
  int _fadeGeneration = 0;
  bool _errorLatched = false;
  int _stemGeneration = 0;

  /// Current real-time mixer parameters targeted by the audio engine.
  TuneAudioParams get currentTuneParams => _currentTuneParams;

  ({double core, double texture, double energy}) _computeStemVolumes(
    TuneAudioParams params,
  ) {
    final rawCore = params.masterGain * params.coreGain;
    final rawTex = _hasTextureStemLoaded
        ? params.masterGain * params.textureGain * 0.85
        : 0.0;
    final rawEnergy = _hasEnergyStemLoaded
        ? params.masterGain * params.energyGain * 0.85
        : 0.0;

    final linearSum = rawCore + rawTex + rawEnergy;
    final peakScale = linearSum > _multiStemHeadroomCeiling
        ? (_multiStemHeadroomCeiling / linearSum)
        : 1.0;

    return (
      core: (rawCore * peakScale * _masterVolumeScale)
          .clamp(0.0, _maxPlayerVolume)
          .toDouble(),
      texture: (rawTex * peakScale * _masterVolumeScale)
          .clamp(0.0, _maxPlayerVolume)
          .toDouble(),
      energy: (rawEnergy * peakScale * _masterVolumeScale)
          .clamp(0.0, _maxPlayerVolume)
          .toDouble(),
    );
  }

  double get _targetCoreVolume => _computeStemVolumes(_smoothedTuneParams).core;

  double get _targetTextureVolume =>
      _computeStemVolumes(_smoothedTuneParams).texture;

  double get _targetEnergyVolume =>
      _computeStemVolumes(_smoothedTuneParams).energy;

  void _initEffects() {
    if (!_usesAndroidAudioEffects || _effectsInitialized) return;
    _effectsInitialized = true;
    unawaited(_loudnessEnhancer.setEnabled(true).catchError((_) {}));
    unawaited(_equalizer.setEnabled(true).catchError((_) {}));
    unawaited(_applyAudioBoost(_targetGainDb));
  }

  Future<void> _applyAudioBoost([double? overrideGainDb]) async {
    if (!_usesAndroidAudioEffects) return;
    try {
      final rawDb = overrideGainDb ?? _smoothedTuneParams.loudnessBoostDb;
      // Scale mapper's 0..6 dB into safe 0..3.5 dB to avoid Android limiter pumping.
      final safeGainDb = (rawDb * 0.55)
          .clamp(0.0, maxSafeTargetGainDb)
          .toDouble();
      await _loudnessEnhancer.setTargetGain(safeGainDb);
    } catch (e) {
      debugPrint('[JustAudioPlayerService] Loudness enhancer error: $e');
    }
  }

  Future<void> _applyEqualizer(TuneAudioParams params) async {
    if (!_usesAndroidAudioEffects) return;
    try {
      if (_eqParams == null) {
        if (!_eqParamsRequested) {
          _eqParamsRequested = true;
          unawaited(
            _equalizer.parameters
                .then((eqParams) {
                  _eqParams = eqParams;
                  unawaited(
                    _applyEqualizerBands(eqParams, _smoothedTuneParams),
                  );
                })
                .catchError((Object e) {
                  debugPrint(
                    '[JustAudioPlayerService] Equalizer params error: $e',
                  );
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
    final maxDb = math.min(eqParams.maxDecibels, _maxSafeEqBoostDb);
    final futures = <Future<void>>[];

    for (var i = 0; i < eqParams.bands.length; i++) {
      final band = eqParams.bands[i];
      final freq = band.centerFrequency;
      final double targetDb;
      if (freq < 300.0) {
        targetDb = params.eqLowDb;
      } else if (freq < 2500.0) {
        targetDb = params.eqMidDb;
      } else {
        targetDb = params.eqHighDb;
      }
      final clampedDb = targetDb.clamp(minDb, maxDb).toDouble();
      final prevDb = _lastAppliedBandGains[i];
      if (prevDb == null || (clampedDb - prevDb).abs() >= 0.25) {
        _lastAppliedBandGains[i] = clampedDb;
        futures.add(band.setGain(clampedDb).catchError((_) {}));
      }
    }

    if (futures.isNotEmpty) {
      await Future.wait(futures);
    }
  }

  Future<void> _applySettledSpeed(TuneAudioParams params) async {
    // Keep speed in a subtle, artifact-free range and never modulate pitch
    // dynamically so Sonic time-stretcher does not smear or detune stems.
    final speed = params.playbackSpeed.clamp(0.94, 1.06).toDouble();
    if ((speed - _lastAppliedSpeed).abs() < 0.015) return;
    _lastAppliedSpeed = speed;

    final futures = <Future<void>>[
      _player.setSpeed(speed).catchError((_) {}),
      if (_hasTextureStemLoaded)
        _texturePlayer!.setSpeed(speed).catchError((_) {}),
      if (_hasEnergyStemLoaded)
        _energyPlayer!.setSpeed(speed).catchError((_) {}),
    ];
    await Future.wait(futures);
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
    _stemGeneration++;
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
        audioSource = AudioSource.uri(
          Uri.parse(soundscape.audioPath),
          tag: mediaItem,
        );
      } else {
        // Hỗ trợ mượt mà cả mp3 lẫn m4a, tự động encode ký tự đặc biệt nếu có
        final safeUri = Uri.parse(
          Uri.encodeFull('asset:///${soundscape.audioPath}'),
        );
        audioSource = AudioSource.uri(safeUri, tag: mediaItem);
      }

      await _player.setAudioSource(audioSource);
      _loadedSoundscapeId = soundscape.id;
      await _player.setLoopMode(LoopMode.one);
      await _player.setVolume(0);
      _startPlayer();
      _updateStatus(AudioEngineStatus.playing);
      _fadeVolumeInBackground(fadeInDuration);
      unawaited(_prepareAndStartStems(soundscape));
      unawaited(_applyAudioBoost());
      unawaited(_applyEqualizer(_smoothedTuneParams));
      unawaited(_applySettledSpeed(_smoothedTuneParams));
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
      ).catchError((Object error, StackTrace stackTrace) {
        debugPrint(
          '[JustAudioPlayerService] Fade-in failed: $error\n$stackTrace',
        );
        _updateStatus(AudioEngineStatus.error);
      }),
    );
  }

  Future<void> _prepareAndStartStems(SoundscapeItem primary) async {
    final generation = _stemGeneration;
    final auxiliary = _stemCandidates
        .where((item) => item.id != primary.id && item.audioPath.isNotEmpty)
        .toList();

    _hasTextureStemLoaded = false;
    _hasEnergyStemLoaded = false;

    if (auxiliary.isNotEmpty && _texturePlayer != null) {
      _hasTextureStemLoaded = await _loadAndPlayStem(
        _texturePlayer,
        auxiliary.first,
        generation,
      );
    } else {
      await _safeStopStem(_texturePlayer);
    }

    if (generation != _stemGeneration) return;
    if (auxiliary.length > 1 && _energyPlayer != null) {
      _hasEnergyStemLoaded = await _loadAndPlayStem(
        _energyPlayer,
        auxiliary[1],
        generation,
      );
    } else {
      await _safeStopStem(_energyPlayer);
    }
    if (generation != _stemGeneration) return;
    _lastAppliedTextureVol = -1;
    _lastAppliedEnergyVol = -1;
    await _applySmoothedParamsStep(_smoothedTuneParams);
  }

  Future<bool> _loadAndPlayStem(
    AudioPlayer stemPlayer,
    SoundscapeItem stem,
    int generation,
  ) async {
    try {
      await stemPlayer.stop();
      final source = stem.isRemote
          ? AudioSource.uri(Uri.parse(stem.audioPath))
          : AudioSource.uri(
              Uri.parse(Uri.encodeFull('asset:///${stem.audioPath}')),
            );
      await stemPlayer.setAudioSource(source);
      if (generation != _stemGeneration) return false;
      await stemPlayer.setLoopMode(LoopMode.one);
      await stemPlayer.setVolume(0);
      final settledSpeed = _smoothedTuneParams.playbackSpeed
          .clamp(0.94, 1.06)
          .toDouble();
      unawaited(stemPlayer.setSpeed(settledSpeed).catchError((_) {}));
      if (generation != _stemGeneration) return false;
      unawaited(stemPlayer.play().catchError((Object _) {}));
      return true;
    } catch (e) {
      debugPrint('[JustAudioPlayerService] Stem load skipped (${stem.id}): $e');
      return false;
    }
  }

  Future<void> _safeStopStem(AudioPlayer? stemPlayer) async {
    if (stemPlayer == null) return;
    try {
      await stemPlayer.stop();
    } catch (_) {}
  }

  @override
  Future<void> pause() async {
    _stemGeneration++;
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
      if (_hasTextureStemLoaded) {
        unawaited(_texturePlayer!.pause().catchError((_) {}));
      }
      if (_hasEnergyStemLoaded) {
        unawaited(_energyPlayer!.pause().catchError((_) {}));
      }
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
        await _texturePlayer!.setVolume(_targetTextureVolume);
        unawaited(_texturePlayer.play().catchError((_) {}));
      }
      if (_hasEnergyStemLoaded) {
        await _energyPlayer!.setVolume(_targetEnergyVolume);
        unawaited(_energyPlayer.play().catchError((_) {}));
      }
      _updateStatus(AudioEngineStatus.playing);
      _fadeVolumeInBackground(const Duration(milliseconds: 600));
      unawaited(_applyAudioBoost());
      unawaited(_applyEqualizer(_smoothedTuneParams));
      unawaited(_applySettledSpeed(_smoothedTuneParams));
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
      unawaited(_texturePlayer!.setVolume(0).catchError((_) {}));
    }
    if (_hasEnergyStemLoaded) {
      unawaited(_energyPlayer!.setVolume(0).catchError((_) {}));
    }
    await _fadeVolume(from: _player.volume, to: 0, duration: duration);
  }

  @override
  Future<void> stop({
    Duration fadeOutDuration = const Duration(milliseconds: 1000),
  }) async {
    _stemGeneration++;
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
      unawaited(
        _texturePlayer!.setVolume(_targetTextureVolume).catchError((_) {}),
      );
    }
    if (_hasEnergyStemLoaded) {
      unawaited(
        _energyPlayer!.setVolume(_targetEnergyVolume).catchError((_) {}),
      );
    }
  }

  @override
  Future<void> configureStems(List<SoundscapeItem> stemCandidates) async {
    _stemCandidates = List<SoundscapeItem>.unmodifiable(stemCandidates);
  }

  @override
  Future<void> applyTuneParams(TuneAudioParams params) async {
    _currentTuneParams = params;

    // Debounce tempo changes until the user settles so Sonic time-stretching
    // does not smear transients or knock stems out of sync during active drags.
    _speedSettleTimer?.cancel();
    if (_loadedSoundscapeId != null &&
        _currentStatus == AudioEngineStatus.playing) {
      _speedSettleTimer = Timer(_speedSettleDelay, () {
        if (_loadedSoundscapeId != null &&
            _currentStatus == AudioEngineStatus.playing) {
          unawaited(_applySettledSpeed(_currentTuneParams));
        }
      });
    }

    if (_loadedSoundscapeId == null ||
        _currentStatus != AudioEngineStatus.playing) {
      // Not actively playing: snap smoothed params immediately so next play starts clean.
      _smoothedTuneParams = params;
      _tuneRampTimer?.cancel();
      _tuneRampTimer = null;
      await _applySmoothedParamsStep(_smoothedTuneParams);
      return;
    }

    // Start smooth 30ms exponential ramp if not already running.
    _tuneRampTimer ??= Timer.periodic(_tuneRampInterval, (_) {
      unawaited(_tickTuneRamp());
    });
  }

  Future<void> _tickTuneRamp() async {
    final target = _currentTuneParams;
    final curr = _smoothedTuneParams;

    final next = TuneAudioParams(
      masterGain: _lerpStep(curr.masterGain, target.masterGain),
      coreGain: _lerpStep(curr.coreGain, target.coreGain),
      textureGain: _lerpStep(curr.textureGain, target.textureGain),
      energyGain: _lerpStep(curr.energyGain, target.energyGain),
      loudnessBoostDb: _lerpStep(curr.loudnessBoostDb, target.loudnessBoostDb),
      eqLowDb: _lerpStep(curr.eqLowDb, target.eqLowDb),
      eqMidDb: _lerpStep(curr.eqMidDb, target.eqMidDb),
      eqHighDb: _lerpStep(curr.eqHighDb, target.eqHighDb),
      playbackSpeed: target.playbackSpeed,
      pitch: target.pitch,
    );

    final converged =
        (next.masterGain - target.masterGain).abs() < 0.002 &&
        (next.coreGain - target.coreGain).abs() < 0.002 &&
        (next.textureGain - target.textureGain).abs() < 0.002 &&
        (next.energyGain - target.energyGain).abs() < 0.002 &&
        (next.loudnessBoostDb - target.loudnessBoostDb).abs() < 0.04 &&
        (next.eqLowDb - target.eqLowDb).abs() < 0.06 &&
        (next.eqMidDb - target.eqMidDb).abs() < 0.06 &&
        (next.eqHighDb - target.eqHighDb).abs() < 0.06;

    _smoothedTuneParams = converged ? target : next;

    if (converged) {
      _tuneRampTimer?.cancel();
      _tuneRampTimer = null;
    }

    if (_isApplyingTuneStep) return;
    _isApplyingTuneStep = true;
    try {
      await _applySmoothedParamsStep(_smoothedTuneParams);
    } finally {
      _isApplyingTuneStep = false;
    }
  }

  double _lerpStep(double current, double target) {
    return current + ((target - current) * _tuneRampAlpha);
  }

  Future<void> _applySmoothedParamsStep(TuneAudioParams params) async {
    final futures = <Future<void>>[];

    if (_loadedSoundscapeId != null &&
        _currentStatus == AudioEngineStatus.playing) {
      final vols = _computeStemVolumes(params);

      // Do not fight an active fade-in / fade-out on the core player.
      if (!_isFading && (vols.core - _lastAppliedCoreVol).abs() >= 0.003) {
        _lastAppliedCoreVol = vols.core;
        futures.add(_player.setVolume(vols.core).catchError((_) {}));
      }

      if (_hasTextureStemLoaded &&
          (vols.texture - _lastAppliedTextureVol).abs() >= 0.003) {
        _lastAppliedTextureVol = vols.texture;
        futures.add(_texturePlayer!.setVolume(vols.texture).catchError((_) {}));
      }

      if (_hasEnergyStemLoaded &&
          (vols.energy - _lastAppliedEnergyVol).abs() >= 0.003) {
        _lastAppliedEnergyVol = vols.energy;
        futures.add(_energyPlayer!.setVolume(vols.energy).catchError((_) {}));
      }
    }

    if ((params.loudnessBoostDb - _lastAppliedBoostDb).abs() >= 0.12) {
      _lastAppliedBoostDb = params.loudnessBoostDb;
      futures.add(_applyAudioBoost(params.loudnessBoostDb));
    }

    final eqChanged =
        _lastAppliedEqLow.isNaN ||
        (params.eqLowDb - _lastAppliedEqLow).abs() >= 0.20 ||
        (params.eqMidDb - _lastAppliedEqMid).abs() >= 0.20 ||
        (params.eqHighDb - _lastAppliedEqHigh).abs() >= 0.20;
    if (eqChanged) {
      _lastAppliedEqLow = params.eqLowDb;
      _lastAppliedEqMid = params.eqMidDb;
      _lastAppliedEqHigh = params.eqHighDb;
      futures.add(_applyEqualizer(params));
    }

    if (futures.isNotEmpty) {
      await Future.wait(futures);
    }
  }

  void _cancelFade() {
    _fadeGeneration++;
    _isFading = false;
  }

  /// Tối ưu tần suất gọi MethodChannel (stepInterval = 100ms) để không gây nghẽn UI/Bridge.
  Future<void> _fadeVolume({
    required double from,
    required double to,
    required Duration duration,
  }) async {
    final generation = ++_fadeGeneration;
    _isFading = true;
    try {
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
    } finally {
      if (generation == _fadeGeneration) {
        _isFading = false;
      }
    }
  }

  @override
  Future<void> dispose() async {
    _stemGeneration++;
    _cancelFade();
    _tuneRampTimer?.cancel();
    _tuneRampTimer = null;
    _speedSettleTimer?.cancel();
    _speedSettleTimer = null;
    await _playerStateSubscription?.cancel();
    await _player.dispose();
    await _texturePlayer?.dispose();
    await _energyPlayer?.dispose();
    await _statusController.close();
  }
}
