import 'package:family_budget/features/category/models/category.dart';
import 'package:family_budget/shared/themes/app_colors.dart';
import 'package:family_budget/shared/widgets/tone_badge.dart';
import 'package:flutter/material.dart';
import 'package:heroicons/heroicons.dart';

/// The icon and the color that the family has chosen for the category.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.category, this.size = ToneBadge.defaultSize});

  final Category? category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = parseHexColor(category?.color);
    final tone = color == null
        ? (background: colors.surfaceContainerHighest, foreground: colors.onSurfaceVariant)
        : toneOf(color, colors.brightness);
    final icon = category?.icon;

    return ToneBadge(
      tone: tone,
      size: size,
      child: icon == null ? const Icon(Icons.category_outlined) : HeroIcon(icon.heroData, size: size * 0.55, color: tone.foreground),
    );
  }
}
