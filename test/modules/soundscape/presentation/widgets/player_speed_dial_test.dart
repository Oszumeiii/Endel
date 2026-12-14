import 'package:flutter/services.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rvc_mobile_application/data/local/shared_prefs/storage.dart';
import 'package:rvc_mobile_application/modules/settings/usage/listening_history.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/cubit/soundscape_cubit.dart';

import 'soundscape_player_test.dart' show PlayerTestAudio, buildPlayerTestApp;

class _QuietTracker extends Fake implements ListeningTracker {
  @override
  void setPlaying(bool playing) {}
  @override
  Future<void> close() async {}
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Storage.setup();
  });

  testWidgets('animated dial supports landscape, escape and back', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(640, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final cubit = SoundscapeCubit(
      audioService: PlayerTestAudio(),
      listeningTracker: _QuietTracker(),
    );
    await tester.pumpWidget(
      buildPlayerTestApp(cubit, reduceMotion: false, onToggleTheme: () {}),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    Future<void> open() async {
      await tester.tap(find.byKey(const Key('speed_dial_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
    }

    await open();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.drag(
      find.byKey(const Key('speed_dial_scroll')),
      const Offset(0, -100),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(
      find.byKey(const Key('settings_button')).hitTestable(),
      findsOneWidget,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const Key('speed_dial_barrier')), findsNothing);

    await open();
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const Key('speed_dial_barrier')), findsNothing);
    expect(find.byKey(const Key('speed_dial_button')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    unawaited(cubit.close());
    await tester.pump();
  });

  for (final dark in [false, true]) {
    testWidgets('speed dial actions and dismissal on narrow screen ($dark)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var themeChanges = 0;
      final cubit = SoundscapeCubit(
        audioService: PlayerTestAudio(),
        listeningTracker: _QuietTracker(),
      );
      await tester.pumpWidget(
        buildPlayerTestApp(
          cubit,
          dark: dark,
          textScale: 1.5,
          onToggleTheme: () => themeChanges++,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      Future<void> tap(String key) async {
        await tester.tap(find.byKey(Key(key)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }

      expect(find.byKey(const Key('toggle_theme_button')), findsNothing);
      await tap('speed_dial_button');
      expect(find.text('Clock mode'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Language'), findsNothing);
      expect(
        tester.getTopLeft(find.byKey(const Key('settings_button'))).dy,
        greaterThan(
          tester.getTopLeft(find.byKey(const Key('toggle_theme_button'))).dy,
        ),
      );
      expect(
        find.byKey(const Key('speed_dial_clock')).hitTestable(),
        findsOneWidget,
      );
      await tap('speed_dial_clock');
      expect(find.byKey(const Key('session_ring_clock')), findsOneWidget);
      expect(find.byKey(const Key('speed_dial_barrier')), findsNothing);

      expect(find.byKey(const Key('clock_mode_button')), findsOneWidget);
      expect(find.byKey(const Key('session_clock')), findsOneWidget);
      await tap('clock_mode_button');
      expect(find.byKey(const Key('session_ring_clock')), findsNothing);
      expect(find.byKey(const Key('clock_mode_button')), findsNothing);
      expect(find.byKey(const Key('session_clock')), findsOneWidget);

      await tap('speed_dial_button');
      await tap('toggle_theme_button');
      expect(themeChanges, 1);
      expect(find.byKey(const Key('speed_dial_barrier')), findsNothing);

      await tap('speed_dial_button');
      await tester.tapAt(const Offset(8, 400));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const Key('speed_dial_barrier')), findsNothing);
      expect(cubit.state.isControlsVisible, isTrue);

      await tap('speed_dial_button');
      await tap('speed_dial_close_button');
      expect(find.byKey(const Key('speed_dial_barrier')), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      unawaited(cubit.close());
      await tester.pump();
    });
  }
}
