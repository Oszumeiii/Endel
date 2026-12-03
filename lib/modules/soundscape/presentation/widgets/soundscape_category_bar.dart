import 'package:flutter/material.dart';
import '../../domain/enums/soundscape_category.dart';

class SoundscapeCategoryBar extends StatelessWidget {
  const SoundscapeCategoryBar({
    super.key,
    required this.selectedCategory,
    required this.onCategorySelected,
  });
  final SoundscapeCategory selectedCategory;
  final ValueChanged<SoundscapeCategory> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: SoundscapeCategory.values.map((category) {
          final selected = category == selectedCategory;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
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
              selectedColor: colors.primaryContainer,
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 12),
              side: BorderSide(
                color: selected
                    ? colors.primary.withValues(alpha: .65)
                    : colors.outlineVariant,
              ),
              onSelected: (_) => onCategorySelected(category),
            ),
          );
        }).toList(),
      ),
    );
  }
}
