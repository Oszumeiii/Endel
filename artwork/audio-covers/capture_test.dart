import 'dart:io';
import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rvc_mobile_application/data/local/shared_prefs/storage.dart';
import 'package:rvc_mobile_application/modules/settings/usage/listening_history.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/enums/soundscape_category.dart';
import 'package:rvc_mobile_application/modules/soundscape/domain/enums/wave_style.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/cubit/soundscape_cubit.dart';
import '../../test/modules/soundscape/presentation/widgets/soundscape_player_test.dart'
    show PlayerTestAudio, buildPlayerTestApp;

void main() {
  testWidgets('capture track covers only in the audio picker', (
    tester,
  ) async {
    // This executable is a Flutter test harness outside the test directory.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    await Storage.setup();
    final fonts = FontLoader('Roboto')
      ..addFont(rootBundle.load('assets/fonts/Roboto/Roboto-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto/Roboto-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto/Roboto-Bold.ttf'));
    await fonts.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    await (FontLoader('monospace')..addFont(
          Future.value(
            ByteData.sublistView(
              File('/System/Library/Fonts/SFNSMono.ttf').readAsBytesSync(),
            ),
          ),
        ))
        .load();
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = FakeViewPadding(top: 177, bottom: 102);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    final captureKey = GlobalKey();
    final audio = PlayerTestAudio();
    final player = SoundscapeCubit(
      audioService: audio,
      listeningTracker: ListeningTracker(elapsed: () => Duration.zero),
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: captureKey,
        child: buildPlayerTestApp(player, reduceMotion: true),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    Future<void> capture(String name) async {
      final errors = <Object>[];
      await tester.runAsync(() async {
        for (final element in find.byType(Image).evaluate().toList()) {
          final image = element.widget as Image;
          await precacheImage(
            image.image,
            element,
            onError: (error, stackTrace) => errors.add(error),
          );
        }
      });
      expect(errors, isEmpty);
      await tester.pump();
      expect(tester.takeException(), isNull);
      final boundary =
          captureKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 3);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'artwork/audio-covers/$name.png',
        ).writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
    }

    await player.selectCategory(SoundscapeCategory.relax);
    final silk = find.byKey(const Key('quick_visual_silk'));
    await tester.ensureVisible(silk);
    await tester.pump();
    await tester.tap(silk);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(player.state.activeWaveStyle, WaveStyle.silk);
    expect(player.state.isAutoVisual, isFalse);
    await tester.tap(find.byKey(const Key('speed_dial_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('speed_dial_clock')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('session_ring_clock')), findsOneWidget);
    expect(find.byKey(const Key('speed_dial_clock')), findsNothing);
    await player.play();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await capture('player-preview');
    await tester.tap(find.byKey(const Key('choose_track_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await capture('tracks-preview');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await player.stop();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    // Stream shutdown can wait on test-zone subscriptions; no active timers remain.
    unawaited(player.close());
    await tester.pump();
    debugPrint(
      'Capture complete: original main header and audio picker with covers.',
    );
  });
}
