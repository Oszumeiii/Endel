import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as zones;
import 'package:timezone/timezone.dart' as tz;
import 'package:rvc_mobile_application/core/language/generated/l10n.dart';
import 'package:rvc_mobile_application/core/services/switch_theme/switch_theme_cubit.dart';
import 'package:rvc_mobile_application/data/local/shared_prefs/storage.dart';
import 'package:rvc_mobile_application/modules/settings/settings_cubit.dart';
import 'package:rvc_mobile_application/modules/settings/settings_data.dart';
import 'package:rvc_mobile_application/modules/settings/settings_screen.dart';
import 'package:rvc_mobile_application/modules/settings/reminder_service.dart';
import 'package:rvc_mobile_application/shared/themes/app_theme.dart';

class FakeReminders extends ReminderService {
  bool allowed = true;
  int requests = 0;
  SettingsData? scheduled;
  @override
  bool get supported => true;
  @override
  Future<bool> requestPermission() async {
    requests++;
    return allowed;
  }

  @override
  Future<void> sync(SettingsData data, {bool vietnamese = false}) async {
    scheduled = data;
  }
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Storage.setup();
    zones.initializeTimeZones();
  });
  setUp(() async => (await SharedPreferences.getInstance()).clear());

  test(
    'onboarding seeds settings and edits persist across reopening',
    () async {
      await Storage.setOnboardingPreferences(
        goal: 'sleep',
        listeningTimes: ['bedtime'],
        sessionMinutes: 25,
      );
      final cubit = SettingsCubit(reminders: FakeReminders());
      expect(cubit.state.goal, 'sleep');
      expect(cubit.state.moments, ['bedtime']);
      expect(cubit.state.minutes, 25);
      await cubit.save(
        cubit.state.copyWith(goal: 'focus', minutes: 15, reduceMotion: true),
      );
      final reloaded = SettingsData.load();
      expect(reloaded.goal, 'focus');
      expect(reloaded.minutes, 15);
      expect(reloaded.reduceMotion, isTrue);
      await cubit.close();
    },
  );

  test(
    'reminders require explicit permission and disabling cancels them',
    () async {
      final reminders = FakeReminders()..allowed = false;
      final cubit = SettingsCubit(reminders: reminders);
      expect(reminders.requests, 0);
      await expectLater(
        cubit.save(cubit.state.copyWith(reminder: true)),
        throwsA(isA<ReminderPermissionDenied>()),
      );
      expect(cubit.state.reminder, isFalse);
      expect(SettingsData.load().reminder, isFalse);
      reminders.allowed = true;
      await cubit.save(
        cubit.state.copyWith(
          reminder: true,
          days: [1, 5],
          reminderMinutes: 540,
        ),
      );
      expect(reminders.scheduled!.days, [1, 5]);
      await cubit.save(cubit.state.copyWith(reminder: false));
      expect(reminders.scheduled!.reminder, isFalse);
      await cubit.close();
    },
  );

  test('weekly reminder chooses future local time across week and DST', () {
    final location = tz.getLocation('America/New_York');
    final now = tz.TZDateTime(location, 2026, 3, 7, 20);
    final next = ReminderService.nextOccurrence(now, DateTime.sunday, 9 * 60);
    expect(next.weekday, DateTime.sunday);
    expect(next.hour, 9);
    expect(next.day, 8);
    expect(next.timeZoneOffset, const Duration(hours: -4));
    final following = ReminderService.nextOccurrence(
      next,
      DateTime.sunday,
      9 * 60,
    );
    expect(following.day, 15);
  });

  test('system theme survives recreation', () async {
    final cubit = SwitchThemeCubit();
    await cubit.setThemeMode(ThemeMode.system);
    await Future<void>.delayed(Duration.zero);
    final restored = SwitchThemeCubit();
    expect(restored.state.themeMode, ThemeMode.system);
    await cubit.close();
    await restored.close();
  });

  for (final dark in [false, true]) {
    testWidgets(
      'simplified settings saves duration on narrow ${dark ? 'dark' : 'light'} screens',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final settings = SettingsCubit(reminders: FakeReminders());
        addTearDown(settings.close);
        await tester.pumpWidget(
          BlocProvider.value(
            value: settings,
            child: MaterialApp(
              theme: dark ? AppTheme.dark : AppTheme.light,
              locale: const Locale('en'),
              localizationsDelegates: const [
                S.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: S.delegate.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  disableAnimations: true,
                  textScaler: TextScaler.linear(1.5),
                ),
                child: child!,
              ),
              home: const SettingsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('settings_language')), findsOneWidget);
        expect(find.byKey(const Key('settings_goal')), findsNothing);
        expect(find.byKey(const Key('settings_volume')), findsNothing);
        await tester.ensureVisible(find.byKey(const Key('settings_duration')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('settings_duration')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('15 minutes'));
        await tester.pumpAndSettle();
        expect(settings.state.minutes, 15);
        expect(SettingsData.load().minutes, 15);
        await tester.ensureVisible(find.byKey(const Key('settings_reminder_time')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('settings_reminder_time')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('settings_reminder')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('settings_reminder_save')));
        await tester.tap(find.byKey(const Key('settings_reminder_save')));
        await tester.pumpAndSettle();
        expect(settings.state.reminder, isTrue);
        expect(SettingsData.load().reminder, isTrue);

        await tester.scrollUntilVisible(
          find.byKey(const Key('weekly_usage_card')),
          200,
          scrollable: find.descendant(
            of: find.byKey(const Key('settings_list')),
            matching: find.byType(Scrollable),
          ).first,
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('usage_week_total')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
