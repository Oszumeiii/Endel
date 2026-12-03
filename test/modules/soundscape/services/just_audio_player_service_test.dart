import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:rvc_mobile_application/modules/soundscape/services/just_audio_player_service.dart';

void main() {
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
