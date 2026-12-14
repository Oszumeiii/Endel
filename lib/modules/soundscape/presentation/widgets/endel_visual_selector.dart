import 'package:flutter/material.dart';

import '../../domain/enums/wave_style.dart';
import '../painters/visual_thumbnail_painter.dart';
import 'player_glass_surface.dart';

/// Chọn nhanh chế độ Auto hoặc một kiểu sóng ngay trên trình phát.
class EndelVisualSelector extends StatelessWidget {
  const EndelVisualSelector({
    super.key,
    required this.activeWaveStyle,
    required this.isAutoVisual,
    required this.onWaveStyleSelected,
  });

  final WaveStyle activeWaveStyle;
  final bool isAutoVisual;
  final ValueChanged<WaveStyle?> onWaveStyleSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          _buildButton(
            context,
            label: 'Auto',
            icon: Icons.auto_awesome_rounded,
            selected: isAutoVisual,
            onTap: () => onWaveStyleSelected(null),
          ),
          for (final style in WaveStyle.values)
            _buildButton(
              context,
              label: style.label,
              icon: style.iconData,
              style: style,
              selected: !isAutoVisual && activeWaveStyle == style,
              onTap: () => onWaveStyleSelected(style),
            ),
        ],
      ),
    );
  }

  Widget _buildButton(
    BuildContext context, {
    required String label,
    required IconData icon,
    WaveStyle? style,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Semantics(
          key: ValueKey('quick_visual_${style?.id ?? 'auto'}'),
          label: label,
          selected: selected,
          button: true,
          child: SizedBox(
            width: 58,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.none,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onTap,
                    child: Stack(
                      children: [
                        _VisualPreview(
                          style: style,
                          icon: icon,
                          selected: selected,
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: selected
                                  ? const PlayerAccentStroke(
                                      circle: true,
                                      width: 2.5,
                                    )
                                  : null,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: selected
                                      ? null
                                      : Border.all(
                                          color: const Color(0xFF565463),
                                          width: 1.2,
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (selected)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 19,
                              height: 19,
                              decoration: BoxDecoration(
                                gradient: playerAccentGradient,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF0F0D1B),
                                  width: 1.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 13,
                                color: Color(0xFF161325),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: selected
                        ? Theme.of(context).colorScheme.onSurface
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 9,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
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

class _VisualPreview extends StatelessWidget {
  const _VisualPreview({
    required this.style,
    required this.icon,
    required this.selected,
  });

  final WaveStyle? style;
  final IconData icon;
  final bool selected;

  // Remove fixed accent colors used internally by some effect painters.
  static const _monochrome = ColorFilter.matrix([
    .2126,
    .7152,
    .0722,
    0,
    0,
    .2126,
    .7152,
    .0722,
    0,
    0,
    .2126,
    .7152,
    .0722,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ]);

  @override
  Widget build(BuildContext context) {
    final wave = style;
    return SizedBox.square(
      dimension: 48,
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: selected
                      ? const [Color(0xFF302843), Color(0xFF181B30)]
                      : const [Color(0xFF292929), Color(0xFF141414)],
                ),
              ),
            ),
            if (wave != null)
              Positioned.fill(
                child: RepaintBoundary(
                  child: selected
                      ? CustomPaint(
                          painter: VisualThumbnailPainter(
                            wave,
                            drawBackdrop: false,
                          ),
                        )
                      : ColorFiltered(
                          colorFilter: _monochrome,
                          child: CustomPaint(
                            painter: VisualThumbnailPainter(
                              wave,
                              drawBackdrop: false,
                              monochrome: true,
                            ),
                          ),
                        ),
                ),
              ),
            if (wave == null)
              Center(
                child: Icon(
                  icon,
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : Colors.white,
                  size: 26,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
