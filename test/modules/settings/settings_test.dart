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
import 'package:rvc_mobile_application/modules/soundscape/domain/enums/soundscape_category.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/cubit/soundscape_cubit.dart';
import 'package:rvc_mobile_application/modules/soundscape/presentation/screens/soundscape_screen.dart';
import 'package:rvc_mobile_application/shared/themes/app_theme.dart';
import '../soundscape/presentation/widgets/soundscape_player_test.dart'
    show PlayerTestAudio;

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
      'settings edits habits on narrow ${dark ? 'dark' : 'light'} screens without interrupting playback',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await Storage.setOnboardingPreferences(
          goal: 'sleep',
          listeningTimes: ['bedtime'],
          sessionMinutes: 25,
        );
        final settings = SettingsCubit(reminders: FakeReminders());
        final theme = SwitchThemeCubit();
        final player = SoundscapeCubit(audioService: PlayerTestAudio());
        addTearDown(settings.close);
        addTearDown(theme.close);
        addTearDown(player.close);
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: settings),
              BlocProvider.value(value: theme),
              BlocProvider.value(value: player),
            ],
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
              home: const SoundscapePlayerView(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('play_pause_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('play_pause_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('settings_button')));
        await tester.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(player.state.isPlaying, isTrue);
        await tester.scrollUntilVisible(
          find.byKey(const Key('settings_goal')),
          250,
          scrollable: find
              .descendant(
                of: find.byKey(const Key('settings_list')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('settings_goal')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Find my focus'));
        await tester.pumpAndSettle();
        expect(settings.state.goal, 'focus');
        expect(player.state.selectedCategory, SoundscapeCategory.sleep);
        expect(player.state.isPlaying, isTrue);
        await tester.scrollUntilVisible(
          find.byKey(const Key('settings_duration')),
          250,
          scrollable: find
              .descendant(
                of: find.byKey(const Key('settings_list')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('settings_duration')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('15 minutes'));
        await tester.pumpAndSettle();
        expect(settings.state.minutes, 15);
        expect(player.state.selectedDuration, const Duration(minutes: 25));
        await tester.scrollUntilVisible(
          find.byKey(const Key('settings_start_session')),
          -250,
          scrollable: find
              .descendant(
                of: find.byKey(const Key('settings_list')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('settings_start_session')));
        await tester.pumpAndSettle();
        expect(player.state.selectedCategory, SoundscapeCategory.focus);
        expect(player.state.selectedDuration, const Duration(minutes: 15));
        expect(player.state.isPlaying, isTrue);
        expect(tester.takeException(), isNull);
        await player.stop();
        await tester.pumpAndSettle();
      },
    );
  }
}
