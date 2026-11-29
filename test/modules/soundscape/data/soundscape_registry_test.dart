import 'package:flutter_test/flutter_test.dart';
import 'package:rvc_mobile_application/modules/soundscape/data/soundscape_registry.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/enums/soundscape_category.dart';

void main() {
  test('registers former Move tracks in their new categories', () {
    final movedTracks = {
      'activity_beatnik': 'assets/audio/activity/beatnik.mp3',
      'activity_farm': 'assets/audio/activity/farm.mp3',
      'activity_moments': 'assets/audio/activity/moments.mp3',
      'activity_rush': 'assets/audio/activity/rush.mp3',
      'activity_sakuriasis': 'assets/audio/activity/sakuriasis.mp3',
      'activity_trailer': 'assets/audio/activity/trailer.mp3',
      'activity_vox': 'assets/audio/activity/vox.mp3',
      'adhd_wealthy3': 'assets/audio/adhd/wealthy3.mp3',
      'adhd_woke2': 'assets/audio/adhd/woke2.mp3',
      'relax_billion': 'assets/audio/relax/billion.mp3',
      'relax_fakie_dakie': 'assets/audio/relax/fakie_dakie.mp3',
    };

    for (final entry in movedTracks.entries) {
      final soundscape = SoundscapeRegistry.getById(entry.key);
      expect(soundscape, isNotNull, reason: entry.key);
      expect(soundscape!.audioPath, entry.value, reason: entry.key);
    }

    expect(
      SoundscapeRegistry.getByCategory(SoundscapeCategory.activity),
      hasLength(12),
    );
    expect(
      SoundscapeRegistry.getByCategory(SoundscapeCategory.adhd),
      hasLength(7),
    );
    expect(
      SoundscapeRegistry.getByCategory(SoundscapeCategory.relax),
      hasLength(11),
    );
    expect(
      SoundscapeCategory.values.map((category) => category.id),
      isNot(contains('move')),
    );
  });
}
