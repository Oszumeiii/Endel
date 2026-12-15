import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvc_mobile_application/modules/soundscape/data/soundscape_registry.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/entities/soundscape_item.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/enums/soundscape_category.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/widgets/soundscape_track_artwork.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all registered covers decode from the Flutter asset bundle', () async {
    final covers = SoundscapeRegistry.allSoundscapes
        .map((track) => track.artworkAsset!)
        .toSet();
    expect(covers, hasLength(30));
    for (final path in covers) {
      final data = await rootBundle.load(path);
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      final frame = await codec.getNextFrame();
      expect(frame.image.width, 512, reason: path);
      expect(frame.image.height, 512, reason: path);
      frame.image.dispose();
      codec.dispose();
    }
  });

  testWidgets('tracks without artwork retain an icon fallback', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SoundscapeTrackArtwork(
            track: SoundscapeItem(
              id: 'new_track',
              title: 'New track',
              subtitle: 'No artwork yet',
              category: SoundscapeCategory.relax,
            ),
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.audiotrack_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
