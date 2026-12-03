import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rvc_mobile_application/data/local/shared_prefs/storage.dart';
import 'package:rvc_mobile_application/core/language/generated/l10n.dart';
import 'package:rvc_mobile_application/modules/settings/usage/listening_history.dart';
import 'package:rvc_mobile_application/modules/settings/usage/weekly_usage_card.dart';
import 'package:rvc_mobile_application/shared/themes/app_theme.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Storage.setup();
  });
  setUp(() async {
    await (await SharedPreferences.getInstance()).clear();
  });

  test(
    'playback crossing midnight is split between local days and survives reload',
    () async {
      final history = ListeningHistory();
      await history.record(
        DateTime(2026, 12, 5, 0, 10),
        const Duration(minutes: 20),
      );
      expect(
        history.durationFor(DateTime(2026, 12, 4)),
        const Duration(minutes: 10),
      );
      expect(
        ListeningHistory().durationFor(DateTime(2026, 12, 5)),
        const Duration(minutes: 10),
      );
      history.dispose();
    },
  );

  test(
    'only playing intervals count, repeated play events and checkpoints do not double count',
    () async {
      final history = ListeningHistory();
      var time = DateTime(2026, 12, 4, 10);
      var elapsed = Duration.zero;
      final tracker = ListeningTracker(
        history: history,
        now: () => time,
        elapsed: () => elapsed,
      );
      void advance(Duration delta) {
        elapsed += delta;
        time = time.add(delta);
      }

      advance(const Duration(minutes: 5));
      tracker.setPlaying(true);
      advance(const Duration(minutes: 2));
      tracker.setPlaying(true);
      await tracker.flush();
      advance(const Duration(minutes: 1));
      tracker.setPlaying(false);
      advance(const Duration(minutes: 10));
      tracker.setPlaying(true);
      advance(const Duration(minutes: 4));
      await tracker.close();
      expect(history.durationFor(time), const Duration(minutes: 7));
      history.dispose();
    },
  );

  test(
    'monotonic elapsed ignores wall clock jumps and concurrent records accumulate',
    () async {
      final history = ListeningHistory();
      var wall = DateTime(2026, 12, 4, 10);
      var elapsed = Duration.zero;
      final tracker = ListeningTracker(
        history: history,
        now: () => wall,
        elapsed: () => elapsed,
      );
      tracker.setPlaying(true);
      elapsed = const Duration(minutes: 1);
      wall = wall.add(const Duration(hours: 3));
      await tracker.close();
      await Future.wait([
        history.record(wall, const Duration(minutes: 2)),
        history.record(wall, const Duration(minutes: 3)),
      ]);
      expect(history.durationFor(wall), const Duration(minutes: 6));
      history.dispose();
    },
  );

  for (final dark in [true, false]) {
    testWidgets(
      'weekly chart ${dark ? 'dark' : 'light'} supports narrow screens, selected days and week navigation',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final history = ListeningHistory();
        await history.record(
          DateTime(2026, 12, 1, 12),
          const Duration(minutes: 30),
        );
        await history.record(
          DateTime(2026, 11, 24, 12),
          const Duration(minutes: 15),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? AppTheme.dark : AppTheme.light,
            locale: const Locale('en'),
            supportedLocales: S.delegate.supportedLocales,
            localizationsDelegates: const [
              S.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(1.5)),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: WeeklyUsageCard(
                  history: history,
                  now: DateTime(2026, 12, 4),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(find.byKey(const Key('usage_week_total'))).data,
          '30 min',
        );
        await tester.tap(find.byKey(const Key('usage_day_1')));
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(find.byKey(const Key('usage_selected_day'))).data,
          contains('30 min'),
        );
        await tester.tap(find.byKey(const Key('usage_previous_week')));
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(find.byKey(const Key('usage_week_total'))).data,
          '15 min',
        );
        await tester.tap(find.byKey(const Key('usage_next_week')));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<IconButton>(find.byKey(const Key('usage_next_week')))
              .onPressed,
          isNull,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        history.dispose();
      },
    );
  }
}
