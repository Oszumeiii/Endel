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
  bool _overflow = false;
  bool _canPrevious = false;
  bool _canNext = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_updateEdges);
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

  void _updateEdges() {
    if (!mounted || !_controller.hasClients) return;
    final position = _controller.position;
    final overflow = position.maxScrollExtent > 1;
    final previous = position.extentBefore > 1;
    final next = position.extentAfter > 1;
    if (_overflow == overflow && _canPrevious == previous && _canNext == next) {
      return;
    }
    setState(() {
      _overflow = overflow;
      _canPrevious = previous;
      _canNext = next;
    });
  }

  void _scroll(int direction) {
    final position = _controller.position;
    _controller.animateTo(
      (position.pixels + direction * position.viewportDimension * .75).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 280),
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
    final colors = Theme.of(context).colorScheme;
    final material = MaterialLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow.withValues(alpha: .18),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: .3)),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        child: Row(
          children: [
            if (_overflow)
              IconButton(
                key: const Key('modes_previous'),
                tooltip: material.previousPageTooltip,
                onPressed: _canPrevious ? () => _scroll(-1) : null,
                style: IconButton.styleFrom(
                  foregroundColor: colors.primary,
                  minimumSize: const Size(40, 48),
                  padding: EdgeInsets.zero,
                ),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
            Expanded(
              child: NotificationListener<ScrollMetricsNotification>(
                onNotification: (_) {
                  WidgetsBinding.instance.addPostFrameCallback(
                    (_) => _updateEdges(),
                  );
                  return false;
                },
                child: SingleChildScrollView(
                  key: const Key('modes_scroll'),
                  controller: _controller,
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: SoundscapeCategory.values.map((category) {
                      final selected = category == widget.selectedCategory;
                      return Padding(
                        key: _modeKeys[category],
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          key: Key('category_${category.id}'),
                          selected: selected,
                          showCheckmark: false,
                          label: Text(
                            category.label.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              letterSpacing: .8,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? colors.onPrimaryContainer
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                          backgroundColor: Colors.transparent,
                          selectedColor: colors.primaryContainer.withValues(
                            alpha: .72,
                          ),
                          surfaceTintColor: Colors.transparent,
                          elevation: 0,
                          pressElevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 12,
                          ),
                          side: BorderSide(
                            color: selected
                                ? colors.primary.withValues(alpha: .65)
                                : colors.outlineVariant,
                          ),
                          onSelected: (_) =>
                              widget.onCategorySelected(category),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
            if (_overflow)
              IconButton(
                key: const Key('modes_next'),
                tooltip: material.nextPageTooltip,
                onPressed: _canNext ? () => _scroll(1) : null,
                style: IconButton.styleFrom(
                  foregroundColor: colors.primary,
                  minimumSize: const Size(40, 48),
                  padding: EdgeInsets.zero,
                ),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
          ],
        ),
      ),
    );
  }
}
