import 'package:flutter/cupertino.dart'
    show
        CupertinoTimerPicker,
        CupertinoTimerPickerMode,
        CupertinoTheme,
        CupertinoThemeData;
import 'package:flutter/material.dart';

import '../../../../core/language/generated/l10n.dart';
import '../cubit/soundscape_cubit.dart';

/// Edits a draft duration. Only Apply changes the active session.
class SessionTimerSheet extends StatefulWidget {
  const SessionTimerSheet({super.key, required this.initial});

  final Duration? initial;

  static Future<({Duration? duration})?> show(
    BuildContext context, {
    required Duration? initial,
  }) => showModalBottomSheet<({Duration? duration})>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => SessionTimerSheet(initial: initial),
  );

  @override
  State<SessionTimerSheet> createState() => _SessionTimerSheetState();
}

class _SessionTimerSheetState extends State<SessionTimerSheet> {
  static const _minimum = SoundscapeCubit.minimumCustomDuration;
  static const _maximum = SoundscapeCubit.maximumCustomDuration;
  int _pickerRevision = 0;
  late Duration _pickerStart;
  late Duration _duration;
  late bool _unlimited;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial ?? const Duration(minutes: 45);
    _duration = initial < _minimum
        ? _minimum
        : initial > _maximum
        ? _maximum
        : initial;
    _pickerStart = _duration;
    _unlimited = widget.initial == null;
  }

  @override
  Widget build(BuildContext context) {
    final s = S.maybeOf(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final vi = Localizations.localeOf(context).languageCode == 'vi';
    final valid = _duration >= _minimum && _duration <= _maximum;

    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: colors.primaryContainer,
                        foregroundColor: colors.onPrimaryContainer,
                        child: const Icon(Icons.timer_outlined),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s?.playerTimer ?? 'Session timer',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        vi
                            ? 'Dừng phát âm thanh khi hết thời gian.'
                            : 'Stop playback when the timer ends.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (!_unlimited) ...[
                        CupertinoTheme(
                          data: CupertinoThemeData(
                            brightness: theme.brightness,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: KeyedSubtree(
                              key: ValueKey(_pickerRevision),
                              child: CupertinoTimerPicker(
                                key: const Key('session_duration_picker'),
                                mode: CupertinoTimerPickerMode.hms,
                                initialTimerDuration: _pickerStart,
                                backgroundColor: Colors.transparent,
                                onTimerDurationChanged: (duration) =>
                                    setState(() => _duration = duration),
                              ),
                            ),
                          ),
                        ),
                        Wrap(
                          spacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final minutes in [15, 30, 45, 60])
                              ChoiceChip(
                                label: Text(
                                  vi ? '$minutes phút' : '$minutes min',
                                ),
                                selected:
                                    _duration == Duration(minutes: minutes),
                                showCheckmark: false,
                                onSelected: (_) => setState(() {
                                  _duration = Duration(minutes: minutes);
                                  _pickerStart = _duration;
                                  _pickerRevision++;
                                }),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          vi
                              ? 'Từ 5 phút đến 8 giờ'
                              : 'From 5 minutes to 8 hours',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: valid
                                ? colors.onSurfaceVariant
                                : colors.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SwitchListTile(
                  key: const Key('unlimited_session_timer'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  tileColor: colors.surfaceContainerHigh,
                  secondary: const Icon(Icons.all_inclusive_rounded),
                  title: Text(vi ? 'Không giới hạn' : 'No time limit'),
                  value: _unlimited,
                  onChanged: (value) => setState(() {
                    _unlimited = value;
                    _pickerStart = _duration;
                  }),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(vi ? 'Hủy' : 'Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        key: const Key('apply_session_duration'),
                        onPressed: _unlimited || valid
                            ? () => Navigator.pop(context, (
                                duration: _unlimited ? null : _duration,
                              ))
                            : null,
                        child: Text(s?.playerApply ?? 'APPLY'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
