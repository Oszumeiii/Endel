import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/language/generated/l10n.dart';
import 'listening_history.dart';

class WeeklyUsageCard extends StatefulWidget {
  const WeeklyUsageCard({super.key, this.history, this.now});
  final ListeningHistory? history;
  final DateTime? now;
  @override
  State<WeeklyUsageCard> createState() => _WeeklyUsageCardState();
}

class _WeeklyUsageCardState extends State<WeeklyUsageCard> {
  int _weekOffset = 0;
  int? _selected;

  String _format(Duration duration) {
    final s = S.of(context);
    if (duration > Duration.zero && duration.inMinutes == 0) {
      return s.usageUnderMinute;
    }
    final minutes = duration.inMinutes;
    return minutes >= 60
        ? '${minutes ~/ 60} ${s.usageHours} ${minutes % 60} ${s.settingsMin}'
        : '$minutes ${s.settingsMin}';
  }

  @override
  Widget build(BuildContext context) {
    final history = widget.history ?? ListeningHistory.shared;
    final colors = Theme.of(context).colorScheme;
    final s = S.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateFormat = DateFormat.MMMd(locale);
    return ListenableBuilder(
      listenable: history,
      builder: (context, _) {
        final now = widget.now ?? DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final monday = DateTime(
          today.year,
          today.month,
          today.day - today.weekday + 1 + _weekOffset * 7,
        );
        final days = List.generate(
          7,
          (i) => DateTime(monday.year, monday.month, monday.day + i),
        );
        final selected = _selected ?? (_weekOffset == 0 ? now.weekday - 1 : 0);

        final values = days.map(history.durationFor).toList();
        final total = values.fold(Duration.zero, (sum, value) => sum + value);
        final peak = values.map((d) => d.inMilliseconds).reduce(math.max);
        final ceilingMinutes = math.max(15, ((peak / 60000) / 15).ceil() * 15);
        final dayLabels = locale.startsWith('vi')
            ? ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN']
            : ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        return Container(
          key: const Key('weekly_usage_card'),
          margin: const EdgeInsets.only(bottom: 28),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: .6),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.bar_chart_rounded,
                    color: colors.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.usageTitle,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _format(total),
                key: const Key('usage_week_total'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                s.usageWeekTotal,
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  IconButton(
                    key: const Key('usage_previous_week'),
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).previousPageTooltip,
                    onPressed: () => setState(() {
                      _weekOffset--;
                      _selected = null;
                    }),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Text(
                      '${dateFormat.format(days.first)} – ${dateFormat.format(days.last)} · ${days.last.year}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('usage_next_week'),
                    tooltip: MaterialLocalizations.of(context).nextPageTooltip,
                    onPressed: _weekOffset < 0
                        ? () => setState(() {
                            _weekOffset++;
                            _selected = null;
                          })
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 180,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 24,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$ceilingMinutes',
                            style: TextStyle(
                              fontSize: 10,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            '0',
                            style: TextStyle(
                              fontSize: 10,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            bottom: 28,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(
                                3,
                                (_) => Divider(
                                  height: 1,
                                  color: colors.outlineVariant.withValues(
                                    alpha: .5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: List.generate(7, (i) {
                              final active = selected == i;
                              final fraction =
                                  (values[i].inMilliseconds /
                                          (ceilingMinutes * 60000))
                                      .clamp(0.0, 1.0);
                              return Expanded(
                                child: Semantics(
                                  label:
                                      '${DateFormat.yMMMMd(locale).format(days[i])}: ${_format(values[i])}',
                                  selected: active,
                                  button: true,
                                  child: Tooltip(
                                    message:
                                        '${dateFormat.format(days[i])} · ${_format(values[i])}',
                                    child: InkWell(
                                      key: Key('usage_day_$i'),
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () =>
                                          setState(() => _selected = i),
                                      child: ExcludeSemantics(
                                        child: Column(
                                          children: [
                                            Expanded(
                                              child: Align(
                                                alignment:
                                                    Alignment.bottomCenter,
                                                child: AnimatedContainer(
                                                  key: Key('usage_bar_$i'),
                                                  duration:
                                                      MediaQuery.disableAnimationsOf(
                                                        context,
                                                      )
                                                      ? Duration.zero
                                                      : const Duration(
                                                          milliseconds: 300,
                                                        ),
                                                  curve: Curves.easeOutCubic,
                                                  width: 22,
                                                  height:
                                                      values[i] == Duration.zero
                                                      ? 3
                                                      : math.max(
                                                          5,
                                                          fraction * 150,
                                                        ),
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          7,
                                                        ),
                                                    gradient:
                                                        values[i] ==
                                                            Duration.zero
                                                        ? null
                                                        : LinearGradient(
                                                            begin: Alignment
                                                                .topCenter,
                                                            end: Alignment
                                                                .bottomCenter,
                                                            colors: active
                                                                ? [
                                                                    colors
                                                                        .primary,
                                                                    colors
                                                                        .tertiary,
                                                                  ]
                                                                : [
                                                                    colors
                                                                        .primary
                                                                        .withValues(
                                                                          alpha:
                                                                              .55,
                                                                        ),
                                                                    colors
                                                                        .tertiary
                                                                        .withValues(
                                                                          alpha:
                                                                              .4,
                                                                        ),
                                                                  ],
                                                          ),
                                                    color:
                                                        values[i] ==
                                                            Duration.zero
                                                        ? colors.outlineVariant
                                                              .withValues(
                                                                alpha: .6,
                                                              )
                                                        : null,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Text(
                                              dayLabels[i],
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: active
                                                    ? colors.primary
                                                    : colors.onSurfaceVariant,
                                                fontWeight: active
                                                    ? FontWeight.w700
                                                    : FontWeight.w400,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: .06),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${dateFormat.format(days[selected])} · ${_format(values[selected])}',
                  key: const Key('usage_selected_day'),
                  style: TextStyle(
                    color: colors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                total == Duration.zero ? s.usageEmpty : s.usageFootnote,
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
