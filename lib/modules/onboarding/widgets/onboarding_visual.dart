import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Decorative previews, deliberately not presented as interactive audio controls.
class OnboardingVisual extends StatelessWidget {
  const OnboardingVisual({
    super.key,
    required this.step,
    required this.previewLabel,
  });
  final int step;
  final String previewLabel;

  @override
  Widget build(BuildContext context) {
    final accent = [
      const Color(0xFFBBD9CF),
      const Color(0xFFB7C3EC),
      const Color(0xFFD4C9AD),
    ][step];
    return Container(
      height: 260,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF0E1514),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: accent.withValues(alpha: .12)),
        gradient: RadialGradient(
          colors: [accent.withValues(alpha: .10), const Color(0xFF0C1112)],
          radius: .8,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: ExcludeSemantics(
                child: CustomPaint(painter: _SoundFieldPainter(step, accent)),
              ),
            ),
            if (step == 0)
              Icon(Icons.graphic_eq_rounded, color: accent, size: 38),
            if (step == 1) ...[
              Positioned(
                left: 24,
                top: 24,
                child: Icon(
                  Icons.tune_rounded,
                  color: accent.withValues(alpha: .65),
                  size: 22,
                ),
              ),
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF151C27),
                  border: Border.all(color: accent),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: .18),
                      blurRadius: 24,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.surround_sound_outlined,
                  color: accent,
                  size: 23,
                ),
              ),
            ],
            if (step == 2)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.nights_stay_outlined, color: accent, size: 22),
                  const SizedBox(height: 12),
                  Text(
                    '25:00',
                    style: TextStyle(
                      color: accent,
                      fontSize: 40,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            Positioned(
              bottom: 17,
              child: Text(
                previewLabel,
                style: TextStyle(
                  color: accent.withValues(alpha: .6),
                  fontSize: 9,
                  letterSpacing: 1.4,
                ),
              ),
            ),
            Positioned(
              top: 20,
              right: 22,
              child: Text(
                '0${step + 1}',
                style: TextStyle(
                  color: accent.withValues(alpha: .4),
                  fontSize: 11,
                  letterSpacing: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoundFieldPainter extends CustomPainter {
  const _SoundFieldPainter(this.step, this.accent);
  final int step;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 5);
    final radius = math.min(size.width * .34, 94.0);
    final paint = Paint()..style = PaintingStyle.stroke;
    if (step == 1) {
      for (int row = 0; row < 13; row++) {
        final path = Path();
        for (int x = 0; x <= size.width.ceil(); x += 2) {
          final y =
              center.dy +
              (row - 6) * 10 +
              math.sin(x / size.width * math.pi * 2 + row * .18) * 24;
          if (x == 0) {
            path.moveTo(x.toDouble(), y);
          } else {
            path.lineTo(x.toDouble(), y);
          }
        }
        paint
          ..strokeWidth = .9
          ..color = accent.withValues(
            alpha: .12 + .28 * (1 - (row - 6).abs() / 7),
          );
        canvas.drawPath(path, paint);
      }
      return;
    }
    for (int ring = 0; ring < 8; ring++) {
      final r = radius * (.48 + ring * .095);
      paint
        ..strokeWidth = ring == 5 ? 1.3 : .7
        ..color = accent.withValues(alpha: ring == 5 ? .65 : .10 + ring * .025);
      final path = Path();
      for (int i = 0; i <= 220; i++) {
        final angle = i / 220 * math.pi * 2;
        final ripple = step == 0
            ? math.sin(angle * 3 + ring * .35) * (3 + ring * .5)
            : 0;
        final p =
            center + Offset(math.cos(angle), math.sin(angle)) * (r + ripple);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(path, paint);
    }
    for (int i = 0; i < 22; i++) {
      final angle = i * 2.399;
      final distance = radius * (1.18 + (i % 4) * .15);
      final position =
          center + Offset(math.cos(angle), math.sin(angle)) * distance;
      canvas.drawCircle(
        position,
        i % 3 == 0 ? 1.6 : .8,
        Paint()..color = accent.withValues(alpha: .18 + (i % 3) * .12),
      );
    }
  }

  @override
  bool shouldRepaint(_SoundFieldPainter oldDelegate) =>
      oldDelegate.step != step || oldDelegate.accent != accent;
}
