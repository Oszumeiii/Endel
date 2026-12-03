import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../domain/entities/visual_theme_config.dart';
import '../visual_painter_strategy.dart';
import 'visual_effects_helper.dart';

/// Luminous aurora ribbons with depth, slowly travelling highlights and a soft halo.
/// Gradients replace blur passes; all movement derives from the shared clock.
class AuroraVisualPainter extends VisualPainterStrategy {
  const AuroraVisualPainter();

  @override
  void paint({
    required Canvas canvas,
    required Size size,
    required Offset center,
    required double baseRadius,
    required double time,
    required bool isPlaying,
    required VisualThemeConfig config,
    double activityFactor = 1,
    double audioReactiveFactor = 1,
  }) {
    if (size.isEmpty) return;
    VisualEffectsHelper.drawBackdrop(
      canvas,
      size,
      config.primaryColor,
      config.accentColor,
      intensity: .6 + .4 * activityFactor,
      enabled: config.drawBackdrop,
    );
    VisualEffectsHelper.drawAtmosphere(
      canvas,
      size,
      center,
      config.primaryColor,
      config.accentColor,
      intensity: activityFactor * .6,
      audioReactiveFactor: audioReactiveFactor,
    );
    final rect = Offset.zero & size;
    final energy = .55 + activityFactor * .45;
    final amplitude =
        size.shortestSide *
        .18 *
        config.deformationIntensity.clamp(.4, 1.8) *
        energy;
    final phase = time * .28;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;
    final count = 24 + config.layerCount.clamp(1, 6) * 3;
    for (var strand = 0; strand < count; strand++) {
      final depth = strand / (count - 1);
      final path = Path();
      for (var segment = 0; segment <= 88; segment++) {
        final u = segment / 88;
        final envelope = math.sin(u * math.pi);
        final x = u * size.width;
        final y =
            center.dy +
            (depth - .5) * size.height * .28 +
            math.sin(u * math.pi * 2.4 + phase + depth * 2.1) *
                amplitude *
                envelope +
            math.cos(u * math.pi * 4 - phase * .7 + depth * 3) *
                amplitude *
                .3 *
                envelope;
        if (segment == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      final front = math.sin(depth * math.pi);
      final alpha = (.16 + .4 * front) * energy;
      line
        ..strokeWidth = .7 + front * .7
        ..shader = LinearGradient(
          colors: [
            config.primaryColor.withValues(alpha: 0),
            config.primaryColor.withValues(alpha: alpha),
            config.accentColor.withValues(alpha: alpha * .9),
            config.accentColor.withValues(alpha: 0),
          ],
          stops: const [0, .25, .7, 1],
        ).createShader(rect);
      canvas.drawPath(path, line);
    }
    line.shader = null;
    VisualEffectsHelper.drawAmbientParticles(
      canvas,
      size,
      time * .35,
      config.accentColor,
      intensity: energy * .5,
      count: 26,
      audioReactiveFactor: audioReactiveFactor,
    );
  }
}
