import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/language/generated/l10n.dart';
import '../../domain/enums/soundscape_category.dart';

class SoundscapeModeMessage extends StatefulWidget {
  const SoundscapeModeMessage({super.key, required this.category});

  final SoundscapeCategory category;

  @override
  State<SoundscapeModeMessage> createState() => _SoundscapeModeMessageState();
}

class _SoundscapeModeMessageState extends State<SoundscapeModeMessage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Locale? _locale;
  final _random = math.Random();
  final _lastIndices = <SoundscapeCategory, int>{};
  late int _messageIndex;

  void _pickMessage() {
    final previous = _lastIndices[widget.category];
    var next = _random.nextInt(previous == null ? 5 : 4);
    if (previous != null && next >= previous) next++;
    _messageIndex = next;
    _lastIndices[widget.category] = next;
  }

  @override
  void initState() {
    super.initState();
    _pickMessage();
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 5))
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed && mounted) setState(() {});
          });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    if (locale != _locale) {
      _locale = locale;
      _controller.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant SoundscapeModeMessage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.category != widget.category) {
      _pickMessage();
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.maybeOf(context);
    final messages = switch (widget.category) {
      SoundscapeCategory.pomodoro =>
        Localizations.localeOf(context).languageCode == 'vi'
            ? [
                'Một phiên làm việc. Một khoảng nghỉ.',
                'Tập trung từng bước nhỏ.',
                'Nghỉ ngơi cũng là một phần của tiến trình.',
                'Tìm nhịp làm việc của bạn.',
                'Bắt đầu nhẹ nhàng, giữ nhịp đều đặn.',
              ]
            : [
                'One work session. One restoring break.',
                'Focus on one small step.',
                'Rest is part of making progress.',
                'Find your working rhythm.',
                'Start gently. Keep a steady rhythm.',
              ],
      SoundscapeCategory.focus => [
        s?.playerMessageFocus ?? "One thing. Your full attention.",
        s?.playerMessageFocus2 ?? "Let the next small step be enough.",
        s?.playerMessageFocus3 ?? "Make room for what matters now.",
        s?.playerMessageFocus4 ?? "Settle in. Begin at your own pace.",
        s?.playerMessageFocus5 ?? "Return gently to the task at hand.",
      ],
      SoundscapeCategory.relax => [
        s?.playerMessageRelax ?? "Let go a little. There’s no rush.",
        s?.playerMessageRelax2 ?? "Let your shoulders soften.",
        s?.playerMessageRelax3 ?? "This moment asks nothing of you.",
        s?.playerMessageRelax4 ?? "Pause here. You have time.",
        s?.playerMessageRelax5 ?? "Give yourself room to unwind.",
      ],
      SoundscapeCategory.sleep => [
        s?.playerMessageSleep ?? "The day is done. Let yourself rest.",
        s?.playerMessageSleep2 ?? "Let tomorrow wait until tomorrow.",
        s?.playerMessageSleep3 ?? "Nothing more to do tonight.",
        s?.playerMessageSleep4 ?? "Close your eyes when you feel ready.",
        s?.playerMessageSleep5 ?? "Let the quiet carry you into rest.",
      ],
      SoundscapeCategory.activity => [
        s?.playerMessageActivity ?? "Find your rhythm. Move your way.",
        s?.playerMessageActivity2 ?? "One step, then another.",
        s?.playerMessageActivity3 ?? "Let the sound move with you.",
        s?.playerMessageActivity4 ?? "Your pace is yours to choose.",
        s?.playerMessageActivity5 ??
            "Stay with the movement, moment by moment.",
      ],
      SoundscapeCategory.adhd => [
        s?.playerMessageAdhd ?? "No pressure. Start with one small thing.",
        s?.playerMessageAdhd2 ?? "A wandering mind can begin again.",
        s?.playerMessageAdhd3 ?? "One small step counts, too.",
        s?.playerMessageAdhd4 ?? "Take a pause whenever you need.",
        s?.playerMessageAdhd5 ?? "Come back gently, at your own pace.",
      ],
    };
    final message = messages[_messageIndex];
    if (_controller.isCompleted) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final palette = const [
      Color(0xFFE1BCFF),
      Color(0xFFC6B9FF),
      Color(0xFFB9D9FF),
      Color(0xFFADE7DD),
      Color(0xFFFFD1E8),
    ];
    final accent = theme.brightness == Brightness.dark
        ? palette[widget.category.index % palette.length]
        : theme.colorScheme.primary;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value;
          final opacity = reducedMotion
              ? 1.0
              : t < .12
              ? Curves.easeOutCubic.transform(t / .12)
              : t > .82
              ? 1 - Curves.easeInCubic.transform((t - .82) / .18)
              : 1.0;
          return Opacity(
            opacity: opacity,
            child: Transform.translate(
              offset: Offset(0, reducedMotion ? 0 : 12 * (1 - opacity)),
              child: Transform.scale(
                scale: reducedMotion ? 1 : .96 + .04 * opacity,
                child: child,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32,
                height: 3,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(3),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: .35),
                      blurRadius: 16,
                    ),
                  ],
                ),
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  key: ValueKey(message),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                    letterSpacing: -.3,
                    shadows: theme.brightness == Brightness.dark
                        ? [
                            Shadow(
                              color: accent.withValues(alpha: .3),
                              blurRadius: 22,
                            ),
                          ]
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
