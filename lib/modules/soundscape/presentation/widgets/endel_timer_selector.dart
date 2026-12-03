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
        !_presets.contains(selectedDuration!.inMinutes);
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
            ? '${selectedDuration!.inMinutes}M'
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
  late int _minutes = widget.initial.inMinutes.clamp(5, 480);
  @override
  Widget build(BuildContext context) {
    final s = S.maybeOf(context);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    s?.playerSetDuration ?? 'Session duration',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: s?.playerClose ?? 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                '$_minutes MIN',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Slider(
              value: _minutes.toDouble(),
              min: 5,
              max: 480,
              divisions: 95,
              label: '$_minutes MIN',
              onChanged: (value) => setState(() => _minutes = value.round()),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final minutes in [5, 10, 20, 25, 90, 120, 480])
                  ChoiceChip(
                    label: Text('$minutes MIN'),
                    selected: _minutes == minutes,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _minutes = minutes),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () =>
                    Navigator.pop(context, Duration(minutes: _minutes)),
                child: Text(s?.playerApply ?? 'APPLY'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
