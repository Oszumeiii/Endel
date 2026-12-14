import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart'
    show CupertinoDatePicker, CupertinoDatePickerMode;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/language/generated/l10n.dart';
import '../../core/language/lang_cubit.dart';
import '../../core/utils/url_launcher_utils.dart';
import 'usage/weekly_usage_card.dart';
import 'settings_cubit.dart';
import 'settings_style.dart';
import 'settings_data.dart';
import 'reminder_service.dart';
import '../onboarding/screen/onboarding_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;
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
    final colors = settingsColors(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = destructive
        ? colors.error
        : dark
        ? settingsAccent(context)
        : const Color(0xFF24405C);
    return SizedBox(
      width: 30,
      height: 40,
      child: Icon(icon, color: color, size: 24),
    );
  }

  Widget _section(String title, List<Widget> children, {String? description}) {
    final theme = Theme.of(context);
    final colors = settingsColors(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                color: settingsAccent(context),
                fontWeight: FontWeight.w700,
                letterSpacing: .3,
              ),
            ),
          ),
          if (description != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
              child: Text(
                description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ),
          Container(
            width: double.infinity,
            decoration: settingsCardDecoration(context),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Material(
                color: Colors.transparent,
                child: ListTileTheme(
                  data: ListTileThemeData(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 4,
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
                  child: DividerTheme(
                    data: DividerThemeData(
                      color: colors.outlineVariant.withValues(alpha: .65),
                    ),
                    child: Column(children: children),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _preferenceRow({
    required Key key,
    required IconData icon,
    required String title,
    required String description,
    required String value,
    required VoidCallback onTap,
  }) {
    final colors = settingsColors(context);
    final accent = settingsAccent(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            constraints.maxWidth < 300 ||
            MediaQuery.textScalerOf(context).scale(14) > 18;
        final valueChip = Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF23263A) : const Color(0xFFF3F4F9),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  value,
                  style: TextStyle(
                    color: dark ? const Color(0xFFDCE0ED) : accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        );
        return InkWell(
          key: key,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                _settingIcon(icon),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          color: colors.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      if (stacked) ...[const SizedBox(height: 10), valueChip],
                    ],
                  ),
                ),
                if (!stacked) ...[
                  const SizedBox(width: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: valueChip,
                  ),
                ],
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: dark
                      ? const Color(0xFF646D87)
                      : const Color(0xFFB4BAC6),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<T?> _showSheet<T>(String title, IconData icon, Widget content) {
    final colors = settingsColors(context);
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (sheetContext) => SingleChildScrollView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _settingIcon(icon),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).closeButtonTooltip,
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                content,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _choose<T>(
    String title,
    T selected,
    Map<T, String> options,
    void Function(T) onSelect, {
    IconData icon = Icons.timer_outlined,
  }) async {
    final colors = settingsColors(context);
    final result = await _showSheet<T>(
      title,
      icon,
      Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final entry in options.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: entry.key == selected
                      ? colors.primary.withValues(alpha: .12)
                      : colors.surfaceContainerLowest,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: entry.key == selected
                          ? colors.primary.withValues(alpha: .6)
                          : colors.outlineVariant.withValues(alpha: .5),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    title: Text(
                      entry.value,
                      style: TextStyle(
                        fontWeight: entry.key == selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: entry.key == selected
                            ? colors.primary
                            : colors.onSurface,
                      ),
                    ),
                    trailing: Icon(
                      entry.key == selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: entry.key == selected
                          ? colors.primary
                          : colors.outline,
                    ),
                    selected: entry.key == selected,
                    onTap: () => Navigator.pop(context, entry.key),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    if (result != null && mounted) onSelect(result);
  }

  Future<void> _chooseReminder(SettingsData data) async {
    var minutes = data.reminderMinutes;
    var enabled = data.reminder;
    final supported = context.read<SettingsCubit>().reminders.supported;
    final result = await _showSheet<SettingsData>(
      S.of(context).settingsReminderTime,
      Icons.notifications_none_rounded,
      StatefulBuilder(
        builder: (context, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile.adaptive(
              key: const Key('settings_reminder'),
              contentPadding: EdgeInsets.zero,
              title: Text(S.of(context).settingsMakeTimeForYourself),
              subtitle: Text(
                supported
                    ? S.of(context).settingsOnlyAtTheTimeAndDays
                    : S.of(context).settingsRemindersAreUnavailableOnThisDevice,
              ),
              value: enabled,
              onChanged: supported
                  ? (value) => setSheetState(() => enabled = value)
                  : null,
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(20),
              ),
              child: SizedBox(
                height: 200,
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.time,
                  initialDateTime: DateTime(
                    2026,
                    1,
                    1,
                    minutes ~/ 60,
                    minutes % 60,
                  ),
                  use24hFormat: MediaQuery.alwaysUse24HourFormatOf(context),
                  onDateTimeChanged: (time) =>
                      minutes = time.hour * 60 + time.minute,
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('settings_reminder_save'),
              style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
              onPressed: () => Navigator.pop(
                context,
                data.copyWith(reminder: enabled, reminderMinutes: minutes),
              ),
              child: Text(MaterialLocalizations.of(context).saveButtonLabel),
            ),
          ],
        ),
      ),
    );
    if (result != null && mounted) await _save(result);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      backgroundColor: settingsBackground(context),
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.chevron_left_rounded, size: 30),
        ),
        title: Text(
          s.settings,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: settingsColors(context).onSurface,
          ),
        ),
        centerTitle: true,
        foregroundColor: settingsColors(context).onSurface,
        backgroundColor: settingsBackground(context),
        scrolledUnderElevation: 0,
        shape: Theme.of(context).brightness == Brightness.dark
            ? Border(
                bottom: BorderSide(
                  color: settingsColors(
                    context,
                  ).outlineVariant.withValues(alpha: .7),
                ),
              )
            : null,
      ),
      body: BlocBuilder<SettingsCubit, SettingsData>(
        builder: (context, data) {
          return AbsorbPointer(
            absorbing: _busy,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  key: const Key('settings_list'),
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                  children: [
                    if (_busy) const LinearProgressIndicator(),
                    _section(
                      s.settingsPreferencesTitle,
                      [
                        _preferenceRow(
                          key: const Key('settings_language'),
                          icon: Icons.language_rounded,
                          title: s.settingsLanguage,
                          value: _vi ? 'Tiếng Việt' : 'English',
                          description: s.settingsLanguageDescription,
                          onTap: () => _choose(
                            'Ngôn ngữ / Language',
                            _vi ? 'vi' : 'en',
                            {'vi': 'Tiếng Việt', 'en': 'English'},
                            (value) => context.read<LangCubit>().setLocale(
                              Locale(value),
                            ),
                            icon: Icons.language_rounded,
                          ),
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        _preferenceRow(
                          key: const Key('settings_duration'),
                          icon: Icons.timer_outlined,
                          title: s.settingsDefaultDuration,
                          value: '${data.minutes} ${s.settingsMinutes}',
                          description: s.settingsDurationDescription,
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
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        _preferenceRow(
                          key: const Key('settings_reminder_time'),
                          icon: Icons.schedule_outlined,
                          title: s.settingsReminderTime,
                          value: TimeOfDay(
                            hour: data.reminderMinutes ~/ 60,
                            minute: data.reminderMinutes % 60,
                          ).format(context),
                          description: s.settingsReminderDescription,
                          onTap: () => _chooseReminder(data),
                        ),
                      ],
                      description: s.settingsPreferencesDescription,
                    ),
                    const WeeklyUsageCard(),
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
                          children: [
                            TextButton.icon(
                              onPressed: () => UrlLauncherUtils.launchUrlString(
                                'https://infomation-app-resona.onrender.com',
                              ),
                              icon: const Icon(Icons.open_in_new_rounded),
                              label: const Text(
                                'https://infomation-app-resona.onrender.com',
                              ),
                            ),
                          ],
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
