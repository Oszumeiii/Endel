import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../shared/themes/app_theme.dart';

/// Decorative sound previews, with no interactive audio controls.
class OnboardingVisual extends StatelessWidget {
  const OnboardingVisual({
    super.key,
    required this.step,
    required this.previewLabel,
  });
  final int step;
  final String previewLabel;

  static const accents = [
    Color(0xFFAC9AFF),
    Color(0xFFFFA4E4),
    Color(0xFF92DCE8),
  ];

  static const lightAccents = [
    Color(0xFF3F6656),
    Color(0xFF876342),
    AppTheme.lightAccent,
  ];

  static Color accentFor(BuildContext context, int step) =>
      (Theme.of(context).brightness == Brightness.dark
      ? accents
      : lightAccents)[step];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final accent = accentFor(context, step);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(36),
        border: Border.all(color: accent.withValues(alpha: .18)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: .14),
            isDark ? const Color(0xFF11162F) : scheme.surfaceContainerLowest,
            isDark ? const Color(0xFF0C122B) : scheme.surface,
          ],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(36),
        child: Column(
          children: [
            SizedBox(
              height: 240,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: CustomPaint(
                        painter: _SoundFieldPainter(step, accent),
                      ),
                    ),
                  ),
                  if (step == 0)
                    Container(
                      width: 86,
                      height: 86,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [accent, const Color(0xFF6553BF)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: .35),
                            blurRadius: 42,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.graphic_eq_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                  if (step == 1)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(
                          3,
                          (i) => _MixerChannel(index: i, accent: accent),
                        ),
                      ),
                    ),
                  if (step == 2)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.nights_stay_rounded,
                          color: accent,
                          size: 25,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '25:00',
                          style: TextStyle(
                            color: isDark ? Colors.white : scheme.onSurface,
                            fontSize: 42,
                            height: 1.1,
                            fontWeight: FontWeight.w300,
                            letterSpacing: -1,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(
                            3,
                            (i) => Container(
                              width: i == 0 ? 18 : 4,
                              height: 4,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                color: accent.withValues(
                                  alpha: i == 0 ? .9 : .3,
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  Positioned(
                    top: 20,
                    left: 22,
                    child: Icon(
                      [
                        Icons.spatial_audio_off_rounded,
                        Icons.tune_rounded,
                        Icons.auto_awesome_rounded,
                      ][step],
                      color: accent.withValues(alpha: .7),
                      size: 18,
                    ),
                  ),
                  Positioned(
                    top: 22,
                    right: 22,
                    child: Text(
                      '0${step + 1}',
                      style: TextStyle(
                        color: accent.withValues(alpha: .6),
                        fontSize: 11,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
              child: Text(
                previewLabel,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: accent.withValues(alpha: .8),
                  fontSize: 10,
                  letterSpacing: 1.4,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MixerChannel extends StatelessWidget {
  const _MixerChannel({required this.index, required this.accent});
  final int index;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    padding: const EdgeInsets.symmetric(vertical: 16),
    decoration: BoxDecoration(
      color: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xE61A203B)
          : Theme.of(context).colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: accent.withValues(alpha: .2)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .2),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          [
            Icons.water_drop_outlined,
            Icons.air_rounded,
            Icons.forest_outlined,
          ][index],
          size: 18,
          color: accent,
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: 20,
          height: 86,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 3,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Positioned(
                bottom: 0,
                child: Container(
                  width: 3,
                  height: [55.0, 32.0, 68.0][index],
                  color: accent.withValues(alpha: .65),
                ),
              ),
              Positioned(
                bottom: [49.0, 26.0, 62.0][index],
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: .35),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SoundFieldPainter extends CustomPainter {
  const _SoundFieldPainter(this.step, this.accent);
  final int step;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 6);
    final radius = math.min(size.width * .35, 96.0);
    canvas.drawCircle(
      center,
      radius * 1.3,
      Paint()
        ..shader = RadialGradient(
          colors: [accent.withValues(alpha: .16), accent.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 1.3)),
    );
    final paint = Paint()..style = PaintingStyle.stroke;
    for (int ring = 0; ring < (step == 2 ? 4 : 6); ring++) {
      paint
        ..strokeWidth = .7
        ..color = accent.withValues(alpha: .08 + ring * .025);
      final r = radius * (.65 + ring * .14);
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: r * 2,
          height: r * (step == 1 ? 1.0 : 2),
        ),
        paint,
      );
    }
    if (step == 2) {
      paint
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = accent;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius * 1.07),
        -math.pi / 2,
        math.pi * 1.45,
        false,
        paint,
      );
    }
    for (int i = 0; i < 18; i++) {
      final angle = i * 2.399;
      final distance = radius * (1.08 + (i % 4) * .13);
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * distance,
        i % 4 == 0 ? 2 : .9,
        Paint()..color = accent.withValues(alpha: .2 + (i % 3) * .16),
      );
    }
  }

  @override
  bool shouldRepaint(_SoundFieldPainter oldDelegate) =>
      oldDelegate.step != step || oldDelegate.accent != accent;
}
