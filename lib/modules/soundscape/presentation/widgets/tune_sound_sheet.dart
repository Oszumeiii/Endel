import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/tune_sound_config.dart';
import '../cubit/soundscape_cubit.dart';
import '../cubit/soundscape_state.dart';

/// Translucent floating 2D Tune Sound pad shared across all 5 Endel modes
/// (Focus, Relax, Sleep, Activity, ADHD).
///
/// - No outer sheet/tab chrome; floats over the live visualizer.
/// - Fully responsive to screen size via [LayoutBuilder] (never overflows).
/// - Fixed 4-edge labels inside the pad: INTENSE (top), SOFT (bottom),
///   DENSE (left), SPARSE (right).
/// - Stays open while the user adjusts freely; tapping outside dismisses
///   and persists the current Tune Sound state.
class TuneSoundSheet extends StatefulWidget {
  const TuneSoundSheet({
    super.key,
    required this.cubit,
    this.hapticEnabled = true,
  });

  final SoundscapeCubit cubit;
  final bool hapticEnabled;

  @override
  State<TuneSoundSheet> createState() => _TuneSoundSheetState();
}

class _TuneSoundSheetState extends State<TuneSoundSheet> {
  static const double _hapticStepThreshold = 0.06;

  TunePosition? _lastHapticPosition;
  bool _isDragging = false;

  @override
  void dispose() {
    // Ensure final state is persisted whenever the overlay closes.
    unawaited(
      widget.cubit.updateTunePosition(
        widget.cubit.state.tunePosition,
        persist: true,
      ),
    );
    super.dispose();
  }

  TunePosition _offsetToPosition(Offset localPosition, double padSize) {
    if (padSize <= 0) return TunePosition.center;
    final x = (localPosition.dx / padSize).clamp(0.0, 1.0).toDouble();
    final y = (1.0 - (localPosition.dy / padSize)).clamp(0.0, 1.0).toDouble();
    return TunePosition.clamped(x, y);
  }

  void _triggerMoveHaptic(TunePosition pos, {bool force = false}) {
    if (!widget.hapticEnabled) return;
    if (force ||
        _lastHapticPosition == null ||
        pos.distanceTo(_lastHapticPosition!) >= _hapticStepThreshold) {
      _lastHapticPosition = pos;
      HapticFeedback.selectionClick();
    }
  }

  void _triggerReleaseHaptic() {
    if (!widget.hapticEnabled) return;
    HapticFeedback.lightImpact();
  }

  void _handleStart(Offset localPosition, double padSize) {
    setState(() => _isDragging = true);
    final pos = _offsetToPosition(localPosition, padSize);
    _triggerMoveHaptic(pos, force: true);
    unawaited(widget.cubit.updateTunePosition(pos, persist: false));
  }

  void _handleUpdate(Offset localPosition, double padSize) {
    final pos = _offsetToPosition(localPosition, padSize);
    _triggerMoveHaptic(pos);
    unawaited(widget.cubit.updateTunePosition(pos, persist: false));
  }

  void _handleEnd(TunePosition finalPosition) {
    setState(() => _isDragging = false);
    _triggerReleaseHaptic();
    unawaited(widget.cubit.updateTunePosition(finalPosition, persist: true));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SoundscapeCubit, SoundscapeState>(
      bloc: widget.cubit,
      buildWhen: (prev, curr) =>
          prev.tunePosition != curr.tunePosition ||
          prev.selectedCategory != curr.selectedCategory,
      builder: (context, state) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final availableW = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width;
            final availableH = constraints.maxHeight.isFinite
                ? constraints.maxHeight
                : MediaQuery.sizeOf(context).height;
            final maxSide = math.min(availableW - 40.0, availableH - 40.0);
            final padSize = maxSide.clamp(160.0, 320.0).toDouble();

            return Center(
              child: _TunePad2D(
                key: const Key('tune_sound_pad'),
                size: padSize,
                position: state.tunePosition,
                isDragging: _isDragging,
                onStart: (offset) => _handleStart(offset, padSize),
                onUpdate: (offset) => _handleUpdate(offset, padSize),
                onEnd: () => _handleEnd(widget.cubit.state.tunePosition),
              ),
            );
          },
        );
      },
    );
  }
}

class _TunePad2D extends StatelessWidget {
  const _TunePad2D({
    super.key,
    required this.size,
    required this.position,
    required this.isDragging,
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
  });

  final double size;
  final TunePosition position;
  final bool isDragging;
  final ValueChanged<Offset> onStart;
  final ValueChanged<Offset> onUpdate;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final puckSize = (size * 0.21).clamp(42.0, 62.0);
    final edgePadding = (size * 0.055).clamp(10.0, 18.0);
    final puckLeft = (position.x * size) - (puckSize / 2);
    final puckTop = ((1.0 - position.y) * size) - (puckSize / 2);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (details) => onStart(details.localPosition),
      onPanUpdate: (details) => onUpdate(details.localPosition),
      onPanEnd: (_) => onEnd(),
      onPanCancel: onEnd,
      onTapDown: (details) => onStart(details.localPosition),
      onTapUp: (_) => onEnd(),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: colors.surfaceContainerLowest.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: colors.primary.withValues(
                  alpha: isDragging ? 0.5 : 0.25,
                ),
                width: 1.0,
              ),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Lissajous vector wave curves + radial glow
                Positioned.fill(
                  child: CustomPaint(
                    painter: _TunePadPainter(
                      position: position,
                      isDragging: isDragging,
                      color: colors.primary,
                    ),
                  ),
                ),

                // Top label: INTENSE
                Positioned(
                  top: edgePadding,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: _InsideEdgeLabel(
                      label: TuneLabels.top.toUpperCase(),
                      emphasis: position.intensity,
                    ),
                  ),
                ),

                // Bottom label: SOFT
                Positioned(
                  bottom: edgePadding,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: _InsideEdgeLabel(
                      label: TuneLabels.bottom.toUpperCase(),
                      emphasis: position.softness,
                    ),
                  ),
                ),

                // Left label: DENSE (vertical)
                Positioned(
                  left: edgePadding,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: RotatedBox(
                      quarterTurns: 3,
                      child: _InsideEdgeLabel(
                        label: TuneLabels.left.toUpperCase(),
                        emphasis: position.density,
                      ),
                    ),
                  ),
                ),

                // Right label: SPARSE (vertical)
                Positioned(
                  right: edgePadding,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: RotatedBox(
                      quarterTurns: 1,
                      child: _InsideEdgeLabel(
                        label: TuneLabels.right.toUpperCase(),
                        emphasis: position.sparseness,
                      ),
                    ),
                  ),
                ),

                // Circular translucent puck with crisp white ring
                Positioned(
                  left: puckLeft.clamp(-puckSize / 2, size - puckSize / 2),
                  top: puckTop.clamp(-puckSize / 2, size - puckSize / 2),
                  child: AnimatedContainer(
                    key: const Key('tune_sound_puck'),
                    duration: isDragging
                        ? Duration.zero
                        : const Duration(milliseconds: 140),
                    width: puckSize,
                    height: puckSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.primary.withValues(alpha: 0.28),
                      border: Border.all(
                        color: colors.secondary.withValues(alpha: 0.96),
                        width: isDragging ? 3.2 : 2.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: colors.primary.withValues(
                            alpha: 0.16 + 0.22 * position.intensity,
                          ),
                          blurRadius: isDragging ? 20 : 14,
                          spreadRadius: isDragging ? 3 : 1,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InsideEdgeLabel extends StatelessWidget {
  const _InsideEdgeLabel({required this.label, required this.emphasis});

  final String label;
  final double emphasis;

  @override
  Widget build(BuildContext context) {
    final alpha = (0.48 + 0.44 * emphasis).clamp(0.48, 0.92);
    return IgnorePointer(
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.visible,
        style: TextStyle(
          color: Theme.of(
            context,
          ).colorScheme.onSurface.withValues(alpha: alpha),
          fontSize: 11,
          fontWeight: emphasis > 0.65 ? FontWeight.w600 : FontWeight.w400,
          letterSpacing: 2.2,
        ),
      ),
    );
  }
}

class _TunePadPainter extends CustomPainter {
  const _TunePadPainter({
    required this.position,
    required this.isDragging,
    required this.color,
  });

  final Color color;

  final TunePosition position;
  final bool isDragging;

  @override
  void paint(Canvas canvas, Size size) {
    final puckOffset = Offset(
      position.x * size.width,
      (1.0 - position.y) * size.height,
    );

    // 1. Soft radial glow centered on puck
    final glowAlpha = 0.12 + 0.18 * position.intensity;
    final glowPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              color.withValues(alpha: glowAlpha),
              color.withValues(alpha: glowAlpha * 0.35),
              Colors.transparent,
            ],
            stops: const [0.0, 0.45, 1.0],
          ).createShader(
            Rect.fromCircle(center: puckOffset, radius: size.width * 0.60),
          );
    canvas.drawRect(Offset.zero & size, glowPaint);

    // 2. Smooth symmetric Lissajous wave curves inspired by Endel's Tune pad
    final curveCount = 2 + (position.density * 2).round(); // 2..4 pairs
    final strokeAlpha = (0.14 + 0.18 * position.intensity).clamp(0.12, 0.36);
    final curvePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0 + 0.5 * position.density
      ..color = color.withValues(alpha: strokeAlpha)
      ..isAntiAlias = true;

    final cx = size.width / 2;
    final cy = size.height / 2;
    final ampX = size.width * (0.28 + 0.16 * position.sparseness);
    final ampY = size.height * (0.36 + 0.12 * position.intensity);
    final freqY = 2.0 + position.density * 1.5;

    for (int c = 0; c < curveCount; c++) {
      final phase = (c / curveCount) * math.pi;
      final path = Path();
      const steps = 96;
      for (int i = 0; i <= steps; i++) {
        final t = (i / steps) * 2 * math.pi;
        final x = cx + ampX * math.sin(t + phase);
        final y = cy + ampY * math.sin(freqY * t + phase * 0.5);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, curvePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TunePadPainter oldDelegate) {
    return oldDelegate.position != position ||
        oldDelegate.isDragging != isDragging ||
        oldDelegate.color != color;
  }
}
