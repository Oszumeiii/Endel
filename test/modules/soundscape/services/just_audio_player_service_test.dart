import 'package:rvc_mobile_application/modules/soundscape/data/soundscape_registry.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:rvc_mobile_application/modules/soundscape/services/just_audio_player_service.dart';

void main() {
  test(
    'new playback preserves mute and needs only the background player',
    () async {
      final player = TestPlayer();
      final service = JustAudioPlayerService(player: player);
      await service.setVolume(0);
      await service.playSoundscape(
        SoundscapeRegistry.allSoundscapes.first,
        fadeInDuration: Duration.zero,
      );
      await Future<void>.delayed(Duration.zero);
      expect(player.level, 0);
      await service.dispose();
    },
  );
  test('Android audio effects are excluded on iOS and web', () {
    final loudnessEnhancer = AndroidLoudnessEnhancer();
    final equalizer = AndroidEqualizer();

    final iosPipeline = JustAudioPlayerService.audioPipelineForPlatform(
      platform: TargetPlatform.iOS,
      isWeb: false,
      loudnessEnhancer: loudnessEnhancer,
      equalizer: equalizer,
    );
    final webPipeline = JustAudioPlayerService.audioPipelineForPlatform(
      platform: TargetPlatform.android,
      isWeb: true,
      loudnessEnhancer: loudnessEnhancer,
      equalizer: equalizer,
    );
    final androidPipeline = JustAudioPlayerService.audioPipelineForPlatform(
      platform: TargetPlatform.android,
      isWeb: false,
      loudnessEnhancer: loudnessEnhancer,
      equalizer: equalizer,
    );

    expect(iosPipeline.androidAudioEffects, isEmpty);
    expect(webPipeline.androidAudioEffects, isEmpty);
    expect(
      androidPipeline.androidAudioEffects,
      equals([loudnessEnhancer, equalizer]),
    );
  });
}

class TestPlayer extends Fake implements AudioPlayer {
  double level = 1;
  @override
  bool get playing => false;
  @override
  double get volume => level;
  @override
  Stream<PlayerState> get playerStateStream => const Stream.empty();
  @override
  Future<void> setVolume(double volume) async {
    level = volume;
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> play() async {}
  @override
  Future<void> setLoopMode(LoopMode mode) async {}
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Future<Duration?> setAudioSource(
    AudioSource source, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
  }) async => const Duration(minutes: 1);
  @override
  Future<void> dispose() async {}
}
