import 'package:flutter/material.dart';
import 'endel_visualizer.dart';
import '../../../../core/language/generated/l10n.dart';
import '../../../../shared/themes/app_theme.dart';
import '../../domain/entities/visual_theme_config.dart';
import '../../domain/enums/wave_style.dart';
import '../cubit/soundscape_cubit.dart';
import '../cubit/soundscape_state.dart';
import '../painters/visual_painter_factory.dart';

class VisualSelectorSheet extends StatelessWidget {
  const VisualSelectorSheet({
    super.key,
    required this.cubit,
    required this.state,
  });
  final SoundscapeCubit cubit;
  final SoundscapeState state;

  @override
  Widget build(BuildContext context) {
    final s = S.maybeOf(context);
    final theme = Theme.of(context);
    Future<void> select(WaveStyle? style) async {
      await cubit.setManualWaveStyle(style);
      if (context.mounted) Navigator.pop(context);
    }

    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .78,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s?.playerVisuals ?? 'Visual space',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: s?.playerClose ?? 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              Text(
                s?.playerVisualDesc ??
                    'Choose the atmosphere for your listening space.',
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      ListTile(
                        key: const Key('visual_auto'),
                        selected: state.isAutoVisual,
                        selectedTileColor: theme.colorScheme.primaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        leading: Icon(
                          Icons.auto_awesome_rounded,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(s?.playerAuto ?? 'Auto'),
                        subtitle: Text(
                          s?.playerAutoDesc ??
                              'Follow the visual style of your selected track.',
                        ),
                        trailing: state.isAutoVisual
                            ? const Icon(Icons.check_circle_rounded)
                            : null,
                        onTap: () => select(null),
                      ),
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final columns =
                              constraints.maxWidth < 330 ||
                                  MediaQuery.textScalerOf(context).scale(1) >
                                      1.3
                              ? 1
                              : 2;
                          final width =
                              (constraints.maxWidth - (columns - 1) * 12) /
                              columns;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final style in WaveStyle.values)
                                SizedBox(
                                  width: width,
                                  child: Semantics(
                                    selected:
                                        !state.isAutoVisual &&
                                        state.activeWaveStyle == style,
                                    child: Material(
                                      color: theme
                                          .colorScheme
                                          .surfaceContainerHighest
                                          .withValues(alpha: .4),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                        side: BorderSide(
                                          color:
                                              !state.isAutoVisual &&
                                                  state.activeWaveStyle == style
                                              ? theme.colorScheme.primary
                                              : theme
                                                    .colorScheme
                                                    .outlineVariant,
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        key: Key('visual_${style.id}'),
                                        onTap: () => select(style),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            RepaintBoundary(
                                              child: SizedBox(
                                                height: 104,
                                                width: double.infinity,
                                                child: SoundscapeVisualSurface(
                                                  child: ColoredBox(
                                                    color: AppTheme.background,
                                                    child: CustomPaint(
                                                      painter:
                                                          VisualThumbnailPainter(
                                                            style,
                                                            drawBackdrop:
                                                                theme
                                                                    .brightness ==
                                                                Brightness.dark,
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Padding(
                                              padding: const EdgeInsets.all(14),
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      style.label,
                                                      style: theme
                                                          .textTheme
                                                          .labelLarge,
                                                    ),
                                                  ),
                                                  if (!state.isAutoVisual &&
                                                      state.activeWaveStyle ==
                                                          style)
                                                    Icon(
                                                      Icons
                                                          .check_circle_rounded,
                                                      color: theme
                                                          .colorScheme
                                                          .primary,
                                                      size: 18,
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                    ],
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

/// A real, frozen render of each effect; the gallery does not run nine tickers.
class VisualThumbnailPainter extends CustomPainter {
  const VisualThumbnailPainter(this.style, {this.drawBackdrop = true});
  final bool drawBackdrop;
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
        primaryColor: AppTheme.gradientStart,
        accentColor: AppTheme.gradientEnd,
      ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(VisualThumbnailPainter oldDelegate) =>
      oldDelegate.style != style || oldDelegate.drawBackdrop != drawBackdrop;
}
