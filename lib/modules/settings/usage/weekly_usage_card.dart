import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/language/generated/l10n.dart';
import '../settings_style.dart';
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

  void _changeWeek(int delta) => setState(() {
    _weekOffset += delta;
    _selected = null;
  });

  @override
  Widget build(BuildContext context) {
    final history = widget.history ?? ListeningHistory.shared;
    final theme = Theme.of(context);
    final colors = settingsColors(context);
    final accent = settingsAccent(context);
    final dark = theme.brightness == Brightness.dark;
    final s = S.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateFormat = DateFormat.MMMd(locale);
    return ListenableBuilder(
      listenable: history,
      builder: (context, _) {
        final now = widget.now ?? DateTime.now();
        final monday = DateTime(
          now.year,
          now.month,
          now.day - now.weekday + 1 + _weekOffset * 7,
        );
        final days = List.generate(
          7,
          (i) => DateTime(monday.year, monday.month, monday.day + i),
        );
        final selected = _selected ?? (_weekOffset == 0 ? now.weekday - 1 : 0);
        final values = days.map(history.durationFor).toList();
        final total = values.fold(Duration.zero, (sum, value) => sum + value);
        final peak = values.map((d) => d.inMilliseconds).reduce(math.max);
        final ceilingMinutes = math.max(30, ((peak / 60000) / 15).ceil() * 15);
        final dayLabels = locale.startsWith('vi')
            ? ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN']
            : ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        final summary = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _format(total),
              key: const Key('usage_week_total'),
              style: theme.textTheme.headlineLarge?.copyWith(
                fontSize: 30,
                color: colors.onSurface,
                fontWeight: FontWeight.w700,
                letterSpacing: -.7,
              ),
            ),
          ],
        );
        final weekPicker = Container(
          decoration: BoxDecoration(
            color: dark ? accent.withValues(alpha: .09) : Colors.white,
            border: Border.all(
              color: dark
                  ? accent.withValues(alpha: .25)
                  : const Color(0xFFE2E4EB),
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              IconButton(
                key: const Key('usage_previous_week'),
                tooltip: MaterialLocalizations.of(context).previousPageTooltip,
                onPressed: () => _changeWeek(-1),
                style: IconButton.styleFrom(
                  foregroundColor: accent,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(40, 44),
                ),
                icon: const Icon(Icons.chevron_left_rounded, size: 20),
              ),
              Expanded(
                child: Text(
                  '${dateFormat.format(days.first)} – ${dateFormat.format(days.last)}, ${days.last.year}',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: colors.onSurface),
                ),
              ),
              IconButton(
                key: const Key('usage_next_week'),
                tooltip: MaterialLocalizations.of(context).nextPageTooltip,
                onPressed: _weekOffset < 0 ? () => _changeWeek(1) : null,
                style: IconButton.styleFrom(
                  foregroundColor: accent,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(40, 44),
                ),
                icon: const Icon(Icons.chevron_right_rounded, size: 20),
              ),
            ],
          ),
        );
        return Padding(
          padding: const EdgeInsets.only(bottom: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.bar_chart_rounded,
                    color: dark ? accent : const Color(0xFF24405C),
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.usageTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                key: const Key('weekly_usage_card'),
                padding: const EdgeInsets.all(18),
                decoration: settingsCardDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    summary,
                    const SizedBox(height: 6),
                    Text(
                      s.usageWeekTotal,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 250),
                        child: weekPicker,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 220,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: 38,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                top: 38,
                                bottom: 28,
                              ),
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (final tick in [
                                    ceilingMinutes,
                                    ceilingMinutes ~/ 2,
                                    0,
                                  ])
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        tick == 0
                                            ? '0'
                                            : '$tick ${s.settingsMin}',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                const plotHeight = 150.0;
                                final fraction =
                                    values[selected].inMilliseconds /
                                    (ceilingMinutes * 60000);
                                final badgeWidth = math.min(
                                  130.0,
                                  constraints.maxWidth,
                                );
                                final badgeLeft =
                                    ((selected + .5) *
                                                constraints.maxWidth /
                                                7 -
                                            badgeWidth / 2)
                                        .clamp(
                                          0.0,
                                          constraints.maxWidth - badgeWidth,
                                        );
                                return Stack(
                                  children: [
                                    Positioned.fill(
                                      top: 40,
                                      bottom: 30,
                                      child: CustomPaint(
                                        painter: _ChartGrid(
                                          colors.outlineVariant.withValues(
                                            alpha: .65,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: List.generate(7, (i) {
                                        final active = selected == i;
                                        final height =
                                            (values[i].inMilliseconds /
                                                    (ceilingMinutes * 60000))
                                                .clamp(0.0, 1.0) *
                                            plotHeight;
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
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                onTap: () => setState(
                                                  () => _selected = i,
                                                ),
                                                child: ExcludeSemantics(
                                                  child: Column(
                                                    children: [
                                                      const SizedBox(
                                                        height: 40,
                                                      ),
                                                      Container(
                                                        height: plotHeight,
                                                        width: 18,
                                                        decoration: BoxDecoration(
                                                          color: accent
                                                              .withValues(
                                                                alpha: dark
                                                                    ? .10
                                                                    : .07,
                                                              ),
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                20,
                                                              ),
                                                        ),
                                                        alignment: Alignment
                                                            .bottomCenter,
                                                        child: AnimatedContainer(
                                                          key: Key(
                                                            'usage_bar_$i',
                                                          ),
                                                          duration:
                                                              MediaQuery.disableAnimationsOf(
                                                                context,
                                                              )
                                                              ? Duration.zero
                                                              : const Duration(
                                                                  milliseconds:
                                                                      300,
                                                                ),
                                                          curve: Curves
                                                              .easeOutCubic,
                                                          height: height,
                                                          width: 18,
                                                          decoration: BoxDecoration(
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  20,
                                                                ),
                                                            gradient: LinearGradient(
                                                              begin: Alignment
                                                                  .topCenter,
                                                              end: Alignment
                                                                  .bottomCenter,
                                                              colors: active
                                                                  ? (dark
                                                                        ? const [
                                                                            Color(
                                                                              0xFF7465F2,
                                                                            ),
                                                                            Color(
                                                                              0xFF929BFF,
                                                                            ),
                                                                          ]
                                                                        : const [
                                                                            Color(
                                                                              0xFF654BE6,
                                                                            ),
                                                                            Color(
                                                                              0xFF5841D8,
                                                                            ),
                                                                          ])
                                                                  : [
                                                                      accent.withValues(
                                                                        alpha:
                                                                            .5,
                                                                      ),
                                                                      accent.withValues(
                                                                        alpha:
                                                                            .3,
                                                                      ),
                                                                    ],
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Expanded(
                                                        child: FittedBox(
                                                          fit: BoxFit.scaleDown,
                                                          child: Text(
                                                            dayLabels[i],
                                                            style: TextStyle(
                                                              fontSize: 11,
                                                              color: active
                                                                  ? accent
                                                                  : colors
                                                                        .onSurfaceVariant,
                                                              fontWeight: active
                                                                  ? FontWeight
                                                                        .w600
                                                                  : FontWeight
                                                                        .w400,
                                                            ),
                                                          ),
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
                                    Positioned(
                                      left: badgeLeft,
                                      bottom:
                                          30 +
                                          fraction.clamp(0.0, 1.0) *
                                              plotHeight +
                                          4,
                                      width: badgeWidth,
                                      child: IgnorePointer(
                                        child: Center(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: dark
                                                  ? const Color(0xFF242744)
                                                  : Colors.white,
                                              boxShadow: [
                                                if (!dark)
                                                  BoxShadow(
                                                    color: const Color(
                                                      0xFF19263A,
                                                    ).withValues(alpha: .08),
                                                    blurRadius: 4,
                                                    offset: const Offset(0, 2),
                                                  ),
                                              ],
                                              borderRadius:
                                                  BorderRadius.circular(7),
                                              border: Border.all(
                                                color: accent.withValues(
                                                  alpha: .25,
                                                ),
                                              ),
                                            ),
                                            child: Text(
                                              _format(values[selected]),
                                              key: const Key(
                                                'usage_selected_day',
                                              ),
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: colors.onSurface,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      total == Duration.zero ? s.usageEmpty : s.usageFootnote,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ChartGrid extends CustomPainter {
  const _ChartGrid(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var row = 0; row < 3; row++) {
      final y = row * size.height / 2;
      for (var x = 0.0; x < size.width; x += 7) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + 3, size.width), y),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ChartGrid oldDelegate) => oldDelegate.color != color;
}
