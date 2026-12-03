import 'package:flutter/cupertino.dart'
    show
        CupertinoTimerPicker,
        CupertinoTimerPickerMode,
        CupertinoTheme,
        CupertinoThemeData;
import 'package:flutter/material.dart';
import '../../../../core/language/generated/l10n.dart';

/// Timer presets wrap at narrow widths and remain separate from audio playback.
class EndelTimerSelector extends StatelessWidget {
  const EndelTimerSelector({
    super.key,
    required this.selectedDuration,
    required this.onDurationSelected,
    this.scrollable = false,
  });
  final bool scrollable;
  final Duration? selectedDuration;
  final ValueChanged<Duration?> onDurationSelected;
  static const _presets = [15, 30, 45, 60];

  @override
  Widget build(BuildContext context) {
    final s = S.maybeOf(context);
    final isCustom =
        selectedDuration != null &&
        !_presets.any(
          (minutes) => selectedDuration == Duration(minutes: minutes),
        );
    final choices = <Widget>[
      for (final minutes in _presets)
        _chip(
          context,
          '${minutes}M',
          selectedDuration == Duration(minutes: minutes),
          () => onDurationSelected(Duration(minutes: minutes)),
        ),
      _chip(
        context,
        isCustom
            ? (selectedDuration!.inSeconds % 60 == 0
                  ? '${selectedDuration!.inMinutes}M'
                  : '${selectedDuration!.inMinutes}M ${selectedDuration!.inSeconds % 60}S')
            : s?.playerCustom ?? 'CUSTOM',
        isCustom,
        () async {
          final chosen = await showModalBottomSheet<Duration>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (_) => _CustomTimerSheet(
              initial: selectedDuration ?? const Duration(minutes: 25),
            ),
          );
          if (chosen != null) onDurationSelected(chosen);
        },
      ),
      _chip(
        context,
        '∞',
        selectedDuration == null,
        () => onDurationSelected(null),
      ),
    ];
    return scrollable
        ? SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < choices.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  choices[i],
                ],
              ],
            ),
          )
        : Wrap(spacing: 6, runSpacing: 6, children: choices);
  }

  Widget _chip(
    BuildContext context,
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    final colors = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: selected ? colors.onPrimaryContainer : colors.onSurfaceVariant,
        ),
      ),
      selected: selected,
      showCheckmark: false,
      selectedColor: colors.primaryContainer,
      side: BorderSide(
        color: selected ? colors.primary : colors.outlineVariant,
      ),
      onSelected: (_) => onTap(),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
    );
  }
}

class _CustomTimerSheet extends StatefulWidget {
  const _CustomTimerSheet({required this.initial});
  final Duration initial;
  @override
  State<_CustomTimerSheet> createState() => _CustomTimerSheetState();
}

class _CustomTimerSheetState extends State<_CustomTimerSheet> {
  late Duration _duration;
  static const _minimum = Duration(minutes: 5);
  static const _maximum = Duration(hours: 8);

  @override
  void initState() {
    super.initState();
    _duration = widget.initial < _minimum
        ? _minimum
        : widget.initial > _maximum
        ? _maximum
        : widget.initial;
  }

  bool get _valid => _duration >= _minimum && _duration <= _maximum;

  @override
  Widget build(BuildContext context) {
    final s = S.maybeOf(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final vi = Localizations.localeOf(context).languageCode == 'vi';
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              s?.playerSetDuration ?? 'Session duration',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            CupertinoTheme(
              data: CupertinoThemeData(
                brightness: theme.brightness,
                primaryColor: colors.primary,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: CupertinoTimerPicker(
                  key: const Key('session_duration_picker'),
                  mode: CupertinoTimerPickerMode.hms,
                  initialTimerDuration: _duration,
                  backgroundColor: Colors.transparent,
                  onTimerDurationChanged: (duration) =>
                      setState(() => _duration = duration),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              vi
                  ? 'Thời lượng từ 5 phút đến 8 giờ'
                  : 'Choose between 5 minutes and 8 hours',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: _valid ? colors.onSurfaceVariant : colors.error,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _roundButton(
                  context,
                  label: vi ? 'Hủy' : 'Cancel',
                  color: colors.surfaceContainerHighest,
                  foreground: colors.onSurface,
                  onPressed: () => Navigator.pop(context),
                ),
                _roundButton(
                  context,
                  key: const Key('apply_session_duration'),
                  label: s?.playerApply ?? 'APPLY',
                  color: colors.primaryContainer,
                  foreground: colors.onPrimaryContainer,
                  onPressed: _valid
                      ? () => Navigator.pop(context, _duration)
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _roundButton(
    BuildContext context, {
    Key? key,
    required String label,
    required Color color,
    required Color foreground,
    required VoidCallback? onPressed,
  }) => SizedBox(
    width: 92,
    height: 92,
    child: OutlinedButton(
      key: key,
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: foreground,
        disabledBackgroundColor: Theme.of(
          context,
        ).colorScheme.surfaceContainerHighest,
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        shape: const CircleBorder(),
        padding: const EdgeInsets.all(8),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    ),
  );
}
