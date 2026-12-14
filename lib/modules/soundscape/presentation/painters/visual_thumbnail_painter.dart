import 'package:flutter/material.dart';

import '../../../../shared/themes/app_theme.dart';
import '../../domain/entities/visual_theme_config.dart';
import '../../domain/enums/wave_style.dart';
import 'visual_painter_factory.dart';

/// A real, frozen render of each effect; the gallery does not run nine tickers.
class VisualThumbnailPainter extends CustomPainter {
  const VisualThumbnailPainter(
    this.style, {
    this.drawBackdrop = true,
    this.monochrome = false,
  });
  final bool drawBackdrop;
  final bool monochrome;
  final WaveStyle style;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    VisualPainterFactory.getPainter(style).paint(
      canvas: canvas,
      size: size,
      center: Offset(size.width / 2, size.height / 2),
      baseRadius: size.shortestSide * .3,
      time: 6,
      isPlaying: true,
      activityFactor: 1,
      config: VisualThemeConfig(
        waveStyle: style,
        drawBackdrop: drawBackdrop,
        primaryColor: monochrome ? Colors.white : AppTheme.gradientStart,
        accentColor: monochrome
            ? const Color(0xFFBDBDBD)
            : AppTheme.gradientEnd,
      ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(VisualThumbnailPainter oldDelegate) =>
      oldDelegate.style != style ||
      oldDelegate.drawBackdrop != drawBackdrop ||
      oldDelegate.monochrome != monochrome;
}
