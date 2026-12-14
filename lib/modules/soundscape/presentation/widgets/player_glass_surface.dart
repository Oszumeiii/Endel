import 'dart:math' as math;
import 'package:flutter/material.dart';

const playerAccentGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF8282FF), Color(0xFFAD83FF), Color(0xFFD676F1)],
);

// Deeper pigments keep white controls legible on bright surfaces.
const playerLightAccentGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF5653C7), Color(0xFF7542B6), Color(0xFF963DA7)],
);

BoxDecoration playerGlassDecoration(
  BuildContext context, {
  double radius = 24,
  bool selected = false,
}) {
  final colors = Theme.of(context).colorScheme;
  final dark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      width: 1.2,
      color: dark
          ? const Color(0xFF595866).withValues(alpha: .75)
          : colors.outlineVariant,
    ),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: dark
          ? (selected
                ? const [Color(0xFF444775), Color(0xFF4C356A)]
                : const [
                    Color(0xE63E3E4B),
                    Color(0xE62B2A39),
                    Color(0xEE252432),
                  ])
          : [colors.surfaceContainerLowest, colors.surfaceContainerHigh],
    ),
    boxShadow: [
      if (selected && dark)
        BoxShadow(
          color: const Color(0xFF9B6CFF).withValues(alpha: .25),
          blurRadius: 16,
        ),
    ],
  );
}

/// Gradient outline shared by selected modes, previews and the play ring.
class PlayerAccentStroke extends CustomPainter {
  const PlayerAccentStroke({
    this.circle = false,
    this.radius = 18,
    this.width = 1.5,
    this.progress = 1,
    this.gradient = playerAccentGradient,
  });

  final bool circle;
  final double radius;
  final double width;
  final double progress;
  final Gradient gradient;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..shader = gradient.createShader(rect);
    if (circle) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        progress.clamp(0, 1) * math.pi * 2,
        false,
        paint,
      );
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(radius)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(PlayerAccentStroke oldDelegate) =>
      circle != oldDelegate.circle ||
      radius != oldDelegate.radius ||
      width != oldDelegate.width ||
      progress != oldDelegate.progress ||
      gradient != oldDelegate.gradient;
}
