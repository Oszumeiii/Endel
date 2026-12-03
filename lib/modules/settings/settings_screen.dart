import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/language/generated/l10n.dart';
import '../../core/language/lang_cubit.dart';
import '../../core/services/switch_theme/switch_theme_cubit.dart';
import 'settings_cubit.dart';
import 'settings_data.dart';
import 'usage/weekly_usage_card.dart';
import 'reminder_service.dart';
import '../onboarding/screen/onboarding_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;
  double? _volumeDraft;
  bool get _vi => Localizations.localeOf(context).languageCode == 'vi';

  Future<void> _save(SettingsData value) => _perform(
    () => context.read<SettingsCubit>().save(value, vietnamese: _vi),
  );

  Future<void> _perform(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ReminderPermissionDenied
                ? S.of(context).settingsNotificationsAreNotAllowedEnableThem
                : S.of(context).settingsUnableToSaveSettingsPleaseTry,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _settingIcon(IconData icon, {bool destructive = false}) {
    final colors = Theme.of(context).colorScheme;
    final color = destructive ? colors.error : colors.primary;
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }

  Widget _section(String title, List<Widget> children) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
                letterSpacing: .3,
              ),
            ),
          ),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: colors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: .6),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Material(
                color: Colors.transparent,
                child: ListTileTheme(
                  data: ListTileThemeData(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 7,
                    ),
                    minLeadingWidth: 38,
                    horizontalTitleGap: 12,
                    iconColor: colors.onSurfaceVariant,
                    titleTextStyle: theme.textTheme.bodyLarge?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                    subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  child: Column(children: children),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sessionCard(
    SettingsData data,
    Map<String, String> goals,
    Map<String, String> moments,
  ) {
    final colors = Theme.of(context).colorScheme;
    final s = S.of(context);
    return Container(
      key: const Key('settings_session_card'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 28),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: colors.primary.withValues(alpha: .2)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.primaryContainer,
            colors.tertiaryContainer.withValues(alpha: .65),
            colors.surface,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _settingIcon(Icons.spatial_audio_off_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  s.settingsSessionTitle,
                  style: TextStyle(
                    color: colors.onPrimaryContainer,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: .6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            goals[data.goal] ?? s.onboardingRelax,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: colors.onPrimaryContainer,
              fontWeight: FontWeight.w600,
              letterSpacing: -.6,
            ),
          ),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${data.minutes}',
                  style: const TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w300,
                    letterSpacing: -2,
                  ),
                ),
                TextSpan(
                  text: '  ${s.settingsMinutes}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            style: TextStyle(color: colors.onPrimaryContainer),
          ),
          if (data.moments.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: data.moments
                  .map(
                    (moment) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surface.withValues(alpha: .6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        moments[moment] ?? moment,
                        style: TextStyle(
                          color: colors.onPrimaryContainer,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('settings_start_session'),
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(s.settingsStart),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _choose<T>(
    String title,
    T selected,
    Map<T, String> options,
    void Function(T) onSelect,
  ) async {
    final result = await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SingleChildScrollView(
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              for (final entry in options.entries)
                ListTile(
                  selected: entry.key == selected,
                  selectedTileColor: Theme.of(
                    context,
                  ).colorScheme.primaryContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(entry.value),
                  trailing: entry.key == selected
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () => Navigator.pop(context, entry.key),
                ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
    if (result != null && mounted) onSelect(result);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.settings,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: BlocBuilder<SettingsCubit, SettingsData>(
        builder: (context, data) {
          final goals = {
            'focus': s.onboardingFocus,
            'relax': s.onboardingRelax,
            'sleep': s.onboardingSleep,
            'activity': s.onboardingActivity,
            'adhd': s.onboardingAdhd,
          };
          final moments = {
            'morning': s.onboardingMorning,
            'work': s.onboardingWork,
            'evening': s.onboardingEvening,
            'bedtime': s.onboardingBedtime,
          };
          final themeModes = {
            ThemeMode.light: s.lightMode,
            ThemeMode.dark: s.darkMode,
            ThemeMode.system: S.of(context).settingsSystem,
          };
          return AbsorbPointer(
            absorbing: _busy,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  key: const Key('settings_list'),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 4, 4, 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.settingsIntroTitle,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -.8,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            s.settingsIntroSubtitle,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                  height: 1.6,
                                ),
                          ),
                        ],
                      ),
                    ),
                    if (_busy) const LinearProgressIndicator(),
                    if (data.personalize) _sessionCard(data, goals, moments),
                    const WeeklyUsageCard(),
                    _section(S.of(context).settingsAppearance, [
                      BlocBuilder<SwitchThemeCubit, SwitchThemeState>(
                        builder: (context, state) => ListTile(
                          leading: _settingIcon(Icons.palette_outlined),
                          title: Text(S.of(context).settingsTheme),
                          subtitle: Text(themeModes[state.themeMode]!),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _choose(
                            S.of(context).settingsTheme,
                            state.themeMode,
                            themeModes,
                            (value) => _perform(
                              () => context
                                  .read<SwitchThemeCubit>()
                                  .setThemeMode(value),
                            ),
                          ),
                        ),
                      ),
                      SwitchListTile.adaptive(
                        key: const Key('settings_reduce_motion'),
                        title: Text(S.of(context).settingsReduceMotion),
                        value: data.reduceMotion,
                        onChanged: (value) =>
                            _save(data.copyWith(reduceMotion: value)),
                      ),
                      ListTile(
                        leading: _settingIcon(Icons.language_rounded),
                        title: Text(S.of(context).settingsLanguage),
                        subtitle: Text(_vi ? 'Tiếng Việt' : 'English'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _choose(
                          'Ngôn ngữ / Language',
                          _vi ? 'vi' : 'en',
                          {'vi': 'Tiếng Việt', 'en': 'English'},
                          (value) => context.read<LangCubit>().setLocale(
                            Locale(value),
                          ),
                        ),
                      ),
                    ]),
                    _section(S.of(context).settingsYourHabits, [
                      SwitchListTile.adaptive(
                        key: const Key('settings_personalize'),
                        title: Text(S.of(context).settingsPersonalization),
                        subtitle: Text(
                          S.of(context).settingsUseYourPreferencesToPrepareNew,
                        ),
                        value: data.personalize,
                        onChanged: (v) => _save(data.copyWith(personalize: v)),
                      ),
                      ListTile(
                        key: const Key('settings_goal'),
                        leading: _settingIcon(Icons.flag_outlined),
                        title: Text(S.of(context).settingsPreferredGoal),
                        subtitle: Text(
                          goals[data.goal] ?? S.of(context).settingsNotSet,
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _choose(
                          S.of(context).settingsPreferredGoal,
                          data.goal,
                          goals,
                          (value) => _save(data.copyWith(goal: value)),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(S.of(context).settingsListeningMoments),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: moments.entries
                                  .map(
                                    (entry) => FilterChip(
                                      key: Key('settings_moment_${entry.key}'),
                                      label: Text(entry.value),
                                      selected: data.moments.contains(
                                        entry.key,
                                      ),
                                      onSelected: (selected) => _save(
                                        data.copyWith(
                                          moments: selected
                                              ? [...data.moments, entry.key]
                                              : data.moments
                                                    .where(
                                                      (m) => m != entry.key,
                                                    )
                                                    .toList(),
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                      ListTile(
                        key: const Key('settings_duration'),
                        leading: _settingIcon(Icons.timer_outlined),
                        title: Text(S.of(context).settingsDefaultDuration),
                        subtitle: Text(
                          '${data.minutes} ${S.of(context).settingsMinutes}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _choose(
                          S.of(context).settingsDefaultDuration,
                          data.minutes,
                          {
                            for (final m in [15, 25, 45, 60])
                              m: '$m ${S.of(context).settingsMinutes}',
                          },
                          (m) => _save(data.copyWith(minutes: m)),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Text(
                          S
                              .of(context)
                              .settingsChangesApplyToNewSessionsCurrent,
                        ),
                      ),
                    ]),
                    _section(S.of(context).settingsReminders, [
                      SwitchListTile.adaptive(
                        key: const Key('settings_reminder'),
                        title: Text(S.of(context).settingsMakeTimeForYourself),
                        subtitle: Text(
                          context.read<SettingsCubit>().reminders.supported
                              ? S.of(context).settingsOnlyAtTheTimeAndDays
                              : S
                                    .of(context)
                                    .settingsRemindersAreUnavailableOnThisDevice,
                        ),
                        value: data.reminder,
                        onChanged:
                            context.read<SettingsCubit>().reminders.supported
                            ? (v) => _save(data.copyWith(reminder: v))
                            : null,
                      ),
                      ListTile(
                        key: const Key('settings_reminder_time'),
                        leading: _settingIcon(Icons.schedule),
                        title: Text(S.of(context).settingsReminderTime),
                        subtitle: Text(
                          TimeOfDay(
                            hour: data.reminderMinutes ~/ 60,
                            minute: data.reminderMinutes % 60,
                          ).format(context),
                        ),
                        onTap: () async {
                          final time = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay(
                              hour: data.reminderMinutes ~/ 60,
                              minute: data.reminderMinutes % 60,
                            ),
                          );
                          if (time != null && mounted) {
                            await _save(
                              data.copyWith(
                                reminderMinutes: time.hour * 60 + time.minute,
                              ),
                            );
                          }
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: List.generate(7, (index) {
                            final day = index + 1;
                            final labels = _vi
                                ? ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN']
                                : [
                                    'Mon',
                                    'Tue',
                                    'Wed',
                                    'Thu',
                                    'Fri',
                                    'Sat',
                                    'Sun',
                                  ];
                            final selected = data.days.contains(day);
                            return FilterChip(
                              label: Text(labels[index]),
                              selected: selected,
                              onSelected: selected && data.days.length == 1
                                  ? null
                                  : (v) => _save(
                                      data.copyWith(
                                        days: v
                                            ? [...data.days, day]
                                            : data.days
                                                  .where((d) => d != day)
                                                  .toList(),
                                      ),
                                    ),
                            );
                          }),
                        ),
                      ),
                    ]),
                    _section(S.of(context).settingsAudio, [
                      ListTile(
                        title: Text(S.of(context).settingsDefaultVolume),
                        leading: _settingIcon(Icons.volume_up_outlined),
                        subtitle: Text(
                          '${((_volumeDraft ?? data.volume) * 100).round()}%',
                        ),
                      ),
                      Slider(
                        key: const Key('settings_volume'),
                        value: _volumeDraft ?? data.volume,
                        divisions: 10,
                        onChanged: (v) => setState(() => _volumeDraft = v),
                        onChangeEnd: (v) async {
                          await _save(data.copyWith(volume: v));
                          if (mounted) setState(() => _volumeDraft = null);
                        },
                      ),
                      ListTile(
                        leading: _settingIcon(Icons.graphic_eq_rounded),
                        title: Text(S.of(context).settingsFadeIn),
                        subtitle: Text(
                          '${data.fadeSeconds} ${S.of(context).settingsSeconds}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _choose(
                          S.of(context).settingsFadeIn,
                          data.fadeSeconds,
                          {
                            for (final v in [0.0, 1.5, 3.0, 5.0])
                              v: '$v ${S.of(context).settingsSeconds}',
                          },
                          (v) => _save(data.copyWith(fadeSeconds: v)),
                        ),
                      ),
                    ]),
                    _section(S.of(context).settingsData, [
                      ListTile(
                        leading: _settingIcon(Icons.auto_stories_outlined),
                        title: Text(S.of(context).settingsReplayIntroduction),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                const OnboardingScreen(previewOnly: true),
                          ),
                        ),
                      ),
                      ListTile(
                        leading: _settingIcon(Icons.info_outline_rounded),
                        title: const Text('Resona'),
                        subtitle: Text(S.of(context).settingsAbout),
                        onTap: () => showAboutDialog(
                          context: context,
                          applicationName: 'Resona',
                        ),
                      ),

                      ListTile(
                        leading: _settingIcon(Icons.phone_iphone_rounded),
                        title: Text(S.of(context).settingsStoredOnThisDevice),
                        subtitle: Text(
                          S
                              .of(context)
                              .settingsYourHabitsAndReminderPreferencesAre,
                        ),
                      ),
                      ListTile(
                        key: const Key('settings_reset'),
                        leading: _settingIcon(
                          Icons.restore_rounded,
                          destructive: true,
                        ),
                        title: Text(S.of(context).settingsResetSettings),
                        onTap: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text(
                                S.of(context).settingsResetSettingsDetail,
                              ),
                              content: Text(
                                S
                                    .of(context)
                                    .settingsResetHabitsAudioPreferencesAndReminders,
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: Text(S.of(context).settingsCancel),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: Text(S.of(context).settingsReset),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true && mounted) {
                            await _save(SettingsData());
                          }
                        },
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
