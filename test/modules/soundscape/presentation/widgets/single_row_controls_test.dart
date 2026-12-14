import 'package:shared_preferences/shared_preferences.dart';
import 'package:rvc_mobile_application/data/local/shared_prefs/storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

  for (final dark in [false, true]) {
    testWidgets(
      'one-row controls fit 320px, large text and long time ($dark)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final audio = PlayerTestAudio();
        final cubit = SoundscapeCubit(
          audioService: audio,
          listeningTracker: _QuietTracker(),
        );
        await tester.pumpWidget(
          buildPlayerTestApp(cubit, dark: dark, textScale: 1.5),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        cubit.selectDuration(const Duration(hours: 8));
        await tester.pump();
        final row = tester.getRect(
          find.byKey(const Key('session_transport_row')),
        );
        for (final key in [
          'session_timer_button',
          'tune_sound_button',
          'reset_timer_button',
          'session_clock',
          'play_pause_button',
        ]) {
          final finder = find.byKey(Key(key));
          final rect = tester.getRect(finder);
          expect(rect.center.dy, closeTo(row.center.dy, 1));
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(320));
        }
        expect(
          find.byKey(const Key('play_pause_button')).hitTestable(),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('session_timer_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(
          find.byKey(const Key('session_duration_picker')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(cubit.close);
      },
    );
  }
}
