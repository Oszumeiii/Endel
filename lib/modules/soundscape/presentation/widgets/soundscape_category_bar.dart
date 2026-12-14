import 'package:flutter/material.dart';
import '../../domain/enums/soundscape_category.dart';

class SoundscapeCategoryBar extends StatefulWidget {
  const SoundscapeCategoryBar({
    super.key,
    required this.selectedCategory,
    required this.onCategorySelected,
  });
  final SoundscapeCategory selectedCategory;
  final ValueChanged<SoundscapeCategory> onCategorySelected;

  @override
  State<SoundscapeCategoryBar> createState() => _SoundscapeCategoryBarState();
}

class _SoundscapeCategoryBarState extends State<SoundscapeCategoryBar> {
  final _controller = ScrollController();
  final _modeKeys = {
    for (final mode in SoundscapeCategory.values) mode: GlobalKey(),
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelected());
  }

  @override
  void didUpdateWidget(covariant SoundscapeCategoryBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCategory != widget.selectedCategory) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelected());
    }
  }

  void _revealSelected() {
    if (!mounted || !_controller.hasClients) return;
    final target = _modeKeys[widget.selectedCategory]?.currentContext
        ?.findRenderObject();
    if (target == null) return;
    _controller.position.ensureVisible(
      target,
      alignment: .5,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final duration = reduced
        ? Duration.zero
        : const Duration(milliseconds: 300);
    final widths = <SoundscapeCategory, double>{};
    for (final mode in SoundscapeCategory.values) {
      final painter = TextPainter(
        text: TextSpan(text: mode.label.toUpperCase(), style: _labelStyle),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      widths[mode] = (painter.width + 66).clamp(106.0, double.infinity);
      painter.dispose();
    }
    final selectedIndex = SoundscapeCategory.values.indexOf(
      widget.selectedCategory,
    );
    final selectedLeft = SoundscapeCategory.values
        .take(selectedIndex)
        .fold<double>(0, (offset, mode) => offset + widths[mode]! + 8);
    final accent = dark ? const Color(0xFFB7A1FF) : const Color(0xFF6550C6);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: SingleChildScrollView(
        key: const Key('modes_scroll'),
        controller: _controller,
        scrollDirection: Axis.horizontal,
        child: Stack(
          children: [
            AnimatedPositionedDirectional(
              duration: duration,
              curve: Curves.easeInOutCubic,
              start: selectedLeft,
              top: 6,
              bottom: 6,
              width: widths[widget.selectedCategory],
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeInOutCubic,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: dark
                        ? const [Color(0xFF674BA8), Color(0xFF45306F)]
                        : const [Color(0xFFE7DCFF), Color(0xFFD6C5FB)],
                  ),
                  border: Border.all(
                    color: dark
                        ? const Color(0xFFC4ACFF)
                        : const Color(0xFF8960DA),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: dark ? .32 : .24),
                      blurRadius: 16,
                      spreadRadius: 1,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              children: SoundscapeCategory.values.map((category) {
                final selected = category == widget.selectedCategory;
                final ink = selected
                    ? (dark ? Colors.white : const Color(0xFF502CA0))
                    : (dark
                          ? const Color(0xFFA4AEBD)
                          : const Color(0xFF78899B));
                return Padding(
                  key: _modeKeys[category],
                  padding: const EdgeInsetsDirectional.only(
                    end: 8,
                    top: 6,
                    bottom: 6,
                  ),
                  child: Semantics(
                    selected: selected,
                    button: true,
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(32),
                      child: InkWell(
                        key: Key('category_${category.id}'),
                        borderRadius: BorderRadius.circular(32),
                        onTap: () => widget.onCategorySelected(category),
                        child: AnimatedContainer(
                          duration: duration,
                          width: widths[category],
                          decoration: selected
                              ? null
                              : BoxDecoration(
                                  borderRadius: BorderRadius.circular(32),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: dark
                                        ? [
                                            Colors.white.withValues(alpha: .09),
                                            Colors.white.withValues(alpha: .03),
                                          ]
                                        : [
                                            Colors.white.withValues(alpha: .85),
                                            Colors.white.withValues(alpha: .45),
                                          ],
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(
                                      alpha: dark ? .16 : .95,
                                    ),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFF536C8D,
                                      ).withValues(alpha: dark ? .06 : .09),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AnimatedScale(
                                    scale: selected ? 1.14 : 1,
                                    duration: duration,
                                    curve: Curves.easeOutCubic,
                                    child: Icon(
                                      _modeIcon(category),
                                      size: 24,
                                      color: ink,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    category.label.toUpperCase(),
                                    style: _labelStyle.copyWith(
                                      color: ink,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              PositionedDirectional(
                                top: -5,
                                end: -6,
                                child: AnimatedScale(
                                  scale: selected ? 1 : 0,
                                  duration: duration,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: accent,
                                      boxShadow: [
                                        BoxShadow(
                                          color: accent.withValues(alpha: .35),
                                          blurRadius: 5,
                                        ),
                                      ],
                                      border: Border.all(
                                        color: dark
                                            ? const Color(0xFF45306F)
                                            : Colors.white,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: const SizedBox.square(dimension: 9),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

const _labelStyle = TextStyle(
  fontSize: 12,
  letterSpacing: .35,
  fontWeight: FontWeight.w700,
);

IconData _modeIcon(SoundscapeCategory category) => switch (category) {
  SoundscapeCategory.relax => Icons.spa_rounded,
  SoundscapeCategory.focus => Icons.self_improvement_rounded,
  SoundscapeCategory.sleep => Icons.nights_stay_rounded,
  SoundscapeCategory.activity => Icons.directions_run_rounded,
  SoundscapeCategory.adhd => Icons.psychology_outlined,
  SoundscapeCategory.pomodoro => Icons.timelapse_rounded,
};
