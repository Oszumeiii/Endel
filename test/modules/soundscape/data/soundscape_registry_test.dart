import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rvc_mobile_application/modules/soundscape/data/soundscape_registry.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/enums/soundscape_category.dart';

void main() {
  test(
    'every audio has its own bundled cover, including reused Pomodoro audio',
    () {
      final coversByAudio = <String, String>{};
      final audioByCover = <String, String>{};
      for (final item in SoundscapeRegistry.allSoundscapes) {
        final cover = item.artworkAsset;
        expect(cover, isNotNull, reason: 'Missing cover for ${item.id}');
        expect(
          File(cover!).existsSync(),
          isTrue,
          reason: 'Missing cover: $cover',
        );
        expect(
          coversByAudio.putIfAbsent(item.audioPath, () => cover),
          cover,
          reason: 'The same audio should keep its cover across categories',
        );
        expect(
          audioByCover.putIfAbsent(cover, () => item.audioPath),
          item.audioPath,
          reason: 'Different audio files should have different covers',
        );
        expect(item.copyWith(title: 'Renamed').artworkAsset, cover);
      }
      expect(coversByAudio, hasLength(30));
    },
  );

  test('every registered soundscape exists on disk and uses mp3 or m4a', () {
    final all = SoundscapeRegistry.allSoundscapes;
    final ids = <String>{};

    for (final item in all) {
      expect(ids.add(item.id), isTrue, reason: 'Duplicate id: ${item.id}');
      final lowerPath = item.audioPath.toLowerCase();
      expect(
        lowerPath.endsWith('.mp3') || lowerPath.endsWith('.m4a'),
        isTrue,
        reason: 'Unsupported audio extension for ${item.id}: ${item.audioPath}',
      );
      expect(
        lowerPath.endsWith('.wav'),
        isFalse,
        reason: 'WAV should not be registered: ${item.audioPath}',
      );
      expect(
        File(item.audioPath).existsSync(),
        isTrue,
        reason: 'Missing asset file for ${item.id}: ${item.audioPath}',
      );
    }
  });

  test('all mp3 and m4a assets in each category are registered', () {
    for (final category in SoundscapeCategory.values) {
      final dir = Directory(category.audioDir);
      expect(
        dir.existsSync(),
        isTrue,
        reason: 'Missing dir: ${category.audioDir}',
      );

      final assetPaths = dir
          .listSync()
          .whereType<File>()
          .map((file) => file.path.replaceAll('\\', '/'))
          .where((path) {
            final lower = path.toLowerCase();
            return lower.endsWith('.mp3') || lower.endsWith('.m4a');
          })
          .toSet();

      final registeredPaths = SoundscapeRegistry.getByCategory(
        category,
      ).map((item) => item.audioPath).toSet();

      expect(
        registeredPaths,
        equals(assetPaths),
        reason: 'Registry out of sync for category ${category.id}',
      );
    }

    expect(SoundscapeRegistry.allSoundscapes, hasLength(36));
  });
}
