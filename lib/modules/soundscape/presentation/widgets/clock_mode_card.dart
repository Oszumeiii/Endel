import 'package:flutter/material.dart';

class ClockModeCard extends StatelessWidget {
  const ClockModeCard({
    super.key,
    required this.circular,
    required this.onToggle,
  });

  final bool circular;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final vi = Localizations.localeOf(context).languageCode == 'vi';
    final mode = circular
        ? (vi ? 'Vòng tròn' : 'Ring clock')
        : (vi ? 'Cổ điển' : 'Classic clock');
    final next = circular
        ? (vi ? 'Đổi sang Cổ điển' : 'Switch to classic clock')
        : (vi ? 'Đổi sang Vòng tròn' : 'Switch to ring clock');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Tooltip(
        message: next,
        child: TextButton(
          key: const Key('clock_mode_button'),
          onPressed: onToggle,
          style: TextButton.styleFrom(
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            foregroundColor: colors.onSurfaceVariant,
            backgroundColor: colors.onSurface.withValues(alpha: .04),
            side: BorderSide(
              color: colors.outlineVariant.withValues(alpha: .65),
            ),
            shape: const StadiumBorder(),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                circular ? Icons.donut_large_rounded : Icons.pin_outlined,
                size: 16,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  mode,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Icon(
                Icons.swap_horiz_rounded,
                size: 14,
                color: colors.onSurfaceVariant.withValues(alpha: .7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
