import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/soundscape_cubit.dart';
import '../cubit/soundscape_state.dart';

class SessionRingClock extends StatelessWidget {
  const SessionRingClock({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final vi = Localizations.localeOf(context).languageCode == 'vi';
    final clock = context.select((SoundscapeCubit cubit) {
      final SoundscapeState state = cubit.state;
      return (
        time: state.formattedDisplayTime,
        progress: state.timerProgress,
        endless: state.isEndless,
        playing: state.isPlaying,
        category: state.selectedCategory.label,
      );
    });
    final accent = dark ? const Color(0xFFBCA6FC) : const Color(0xFF7450AD);
    final ink = dark ? const Color(0xFFF5F1FF) : const Color(0xFF33264E);
    final units = clock.time == '∞'
        ? (vi ? 'Không giới hạn' : 'Unlimited')
        : clock.time.length > 5
        ? (vi ? 'Giờ' : 'Hours')
        : (vi ? 'Phút' : 'Minutes');
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = (constraints.biggest.shortestSide - 12).clamp(
            0.0,
            360.0,
          );
          return Center(
            child: SizedBox.square(
              key: const Key('session_ring_clock'),
              dimension: size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(painter: _StardustRing(accent)),
                    ),
                  ),
                  Positioned.fill(
                    child: _RingLight(
                      accent: accent,
                      progress: clock.progress,
                      endless: clock.endless,
                      animate:
                          clock.playing &&
                          !MediaQuery.disableAnimationsOf(context),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: size * .14),
                    child: Semantics(
                      key: const Key('session_clock'),
                      label: '${clock.time}, ${clock.category}',
                      excludeSemantics: true,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              clock.time,
                              style: TextStyle(
                                fontSize: size * .185,
                                height: 1.05,
                                color: ink,
                                fontWeight: FontWeight.w300,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                shadows: [
                                  Shadow(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.surface,
                                    blurRadius: 5,
                                  ),
                                ],
                              ),
                            ),
                            if (size >= 128) ...[
                              SizedBox(height: size * .027),
                              Text(
                                '${units.toUpperCase()}\n${clock.category.toUpperCase()}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: (size * .033).clamp(9, 12),
                                  height: 1.45,
                                  letterSpacing: 1.6,
                                  fontWeight: FontWeight.w600,
                                  color: ink.withValues(alpha: .78),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

const _turn = 2 * math.pi;

class _StardustRing extends CustomPainter {
  const _StardustRing(this.accent);
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide * .445;
    if (radius < 8) return;
    final center = size.center(Offset.zero);
    // A stable seed keeps the dust in place as the time or theme changes.
    final random = math.Random(42);
    final paint = Paint();
    for (var i = 0; i < 560; i++) {
      final angle = random.nextDouble() * _turn;
      final distance =
          radius * (1 + (random.nextDouble() - .5) * (i % 8 == 0 ? .09 : .015));
      final point =
          center + Offset(math.cos(angle), math.sin(angle)) * distance;
      paint.color = accent.withValues(alpha: .18 + random.nextDouble() * .60);
      canvas.drawCircle(
        point,
        (.25 + random.nextDouble() * .55) * radius / 125,
        paint,
      );
    }
    for (var i = 0; i < 12; i++) {
      final angle = i * _turn / 12;
      final point =
          center + Offset(math.cos(angle), math.sin(angle)) * radius * 1.085;
      canvas.drawCircle(point, radius * .013, paint..color = accent);
    }
  }

  @override
  bool shouldRepaint(_StardustRing old) => old.accent != accent;
}

class _RingLight extends StatefulWidget {
  const _RingLight({
    required this.accent,
    required this.progress,
    required this.endless,
    required this.animate,
  });
  final Color accent;
  final double progress;
  final bool endless;
  final bool animate;

  @override
  State<_RingLight> createState() => _RingLightState();
}

class _RingLightState extends State<_RingLight>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_RingLight old) {
    super.didUpdateWidget(old);
    if (old.animate == widget.animate) return;
    if (widget.animate) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _ProgressLight(
        widget.accent,
        widget.progress,
        widget.endless,
        _pulse,
      ),
    ),
  );
}

class _ProgressLight extends CustomPainter {
  _ProgressLight(this.accent, this.progress, this.endless, this.pulse)
    : super(repaint: pulse);
  final Color accent;
  final double progress;
  final bool endless;
  final Animation<double> pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide * .445;
    if (radius < 8) return;
    final center = size.center(Offset.zero);
    final sweep = progress * _turn;
    final rect = Rect.fromCircle(center: center, radius: radius);
    if (!endless) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..shader = SweepGradient(
            transform: const GradientRotation(-math.pi / 2),
            colors: [
              accent.withValues(alpha: .15),
              accent.withValues(alpha: .75),
              accent.withValues(alpha: .35),
            ],
          ).createShader(rect),
      );
    }
    final angle = (endless ? 0 : sweep) - math.pi / 2;
    final tip = center + Offset(math.cos(angle), math.sin(angle)) * radius;
    final glow = radius * (.060 + .018 * pulse.value);
    canvas.drawCircle(
      tip,
      glow,
      Paint()
        ..shader = RadialGradient(
          colors: [accent, accent.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: tip, radius: glow)),
    );
    canvas.drawCircle(tip, radius * .019, Paint()..color = accent);
    canvas.drawCircle(tip, radius * .011, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_ProgressLight old) =>
      old.progress != progress ||
      old.endless != endless ||
      old.accent != accent ||
      old.pulse != pulse;
}
