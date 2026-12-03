import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../domain/entities/visual_theme_config.dart';
import '../visual_painter_strategy.dart';
import 'visual_effects_helper.dart';

/// Slowly precessing orbital ribbons with travelling luminous satellites.
class OrbitVisualPainter extends VisualPainterStrategy {
  const OrbitVisualPainter();

  @override
  void paint({
    required Canvas canvas,
    required Size size,
    required Offset center,
    required double baseRadius,
    required double time,
    required bool isPlaying,
    required VisualThemeConfig config,
    double activityFactor = 1.0,
    double audioReactiveFactor = 1.0,
  }) {
    if (size.isEmpty) return;
    VisualEffectsHelper.drawBackdrop(
      canvas,
      size,
      config.primaryColor,
      config.accentColor,
      enabled: config.drawBackdrop,
      intensity: activityFactor,
    );
    final energy = (.55 + activityFactor * .45) * audioReactiveFactor;
    final radius =
        math.min(baseRadius, size.shortestSide * .36) *
        (1 + math.sin(time * .35) * .035) *
        (1 + (audioReactiveFactor - 1) * .2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final count = config.layerCount.clamp(2, 6) + 2;
    for (int ring = 0; ring < count; ring++) {
      final phase = ring * math.pi / count + time * .085;
      final tilt = .28 + .16 * math.sin(time * .19 + ring * .8);
      final r = radius * (.82 + ring * .055);
      Offset point(double angle) {
        final x = math.cos(angle) * r;
        final y = math.sin(angle) * r * tilt;
        return center +
            Offset(
              x * math.cos(phase) - y * math.sin(phase),
              x * math.sin(phase) + y * math.cos(phase),
            );
      }

      final color = Color.lerp(
        config.primaryColor,
        config.accentColor,
        ring / count,
      )!;
      final path = Path();
      for (int i = 0; i <= 120; i++) {
        final p = point(i / 120 * math.pi * 2);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      // A wide translucent stroke gives a soft halo without an offscreen blur.
      paint
        ..color = color.withValues(alpha: (.08 * energy).clamp(0, 1))
        ..strokeWidth = 7;
      canvas.drawPath(path, paint);
      paint
        ..color = color.withValues(alpha: (.52 * energy).clamp(0, 1))
        ..strokeWidth = 1.25;
      canvas.drawPath(path, paint);
      final angle = time * (.28 + ring * .035) + ring * 1.9;
      for (int trail = 12; trail >= 0; trail--) {
        final strength = 1 - trail / 13;
        canvas.drawCircle(
          point(angle - trail * .025),
          1.2 + strength * 1.5,
          Paint()
            ..color = color.withValues(
              alpha: (strength * .8 * energy).clamp(0, 1),
            ),
        );
      }
    }
    canvas.drawCircle(
      center,
      3.5 + math.sin(time * .6) * .5,
      Paint()..color = config.primaryColor.withValues(alpha: .85),
    );
  }
}
