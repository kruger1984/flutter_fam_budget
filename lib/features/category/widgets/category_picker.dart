import 'package:family_budget/features/category/models/category.dart';
import 'package:family_budget/features/category/widgets/category_badge.dart';
import 'package:family_budget/shared/widgets/picker_field.dart';
import 'package:family_budget/shared/widgets/picker_sheet.dart';
import 'package:flutter/material.dart';

/// The category of a record. The list is grouped by parent, with the recently used ones on top.
class CategoryField extends StatelessWidget {
  const CategoryField({
    super.key,
    required this.categories,
    required this.selected,
    required this.onChanged,
    this.recentIds = const [],
    this.validator,
  });

  /// Root categories with their children.
  final List<Category> categories;
  final Category? selected;
  final ValueChanged<Category> onChanged;
  final List<int> recentIds;
  final String? Function()? validator;

  @override
  Widget build(BuildContext context) {
    final category = selected;

    return PickerField(
      label: 'Категорія',
      placeholder: 'Не обрано',
      badge: category == null ? null : CategoryBadge(category: category, size: PickerField.badgeSize),
      title: category?.name,
      details: category == null ? null : _parentName(category),
      validator: validator,
      onTap: () async {
        final picked = await showCategoryPicker(context, categories: categories, selectedId: category?.id, recentIds: recentIds);
        if (picked == null) return false;
        onChanged(picked);
        return true;
      },
    );
  }

  String? _parentName(Category category) => categories.where((c) => c.id == category.parentId).firstOrNull?.name;
}

Future<Category?> showCategoryPicker(
  BuildContext context, {
  required List<Category> categories,
  int? selectedId,
  List<int> recentIds = const [],
}) {
  final roots = categories.where((c) => c.isRoot).toList();
  final groups = roots.where((c) => c.children.isNotEmpty).toList();
  final single = roots.where((c) => c.children.isEmpty).toList();

  // A record goes to a subcategory when the category has them.
  final parents = {for (final root in groups) for (final child in root.children) child.id: root};
  final selectable = {for (final c in [...groups.expand((c) => c.children), ...single]) c.id: c};
  final recent = [for (final id in recentIds) ?selectable[id]];

  return showPickerSheet<Category>(
    context,
    title: 'Категорія',
    rows: (context) {
      Widget row(Category category, {String? parentName}) => _CategoryRow(
        category: category,
        parentName: parentName,
        isSelected: category.id == selectedId,
      );

      return [
        if (recent.isNotEmpty) ...[
          const _GroupTitle('Недавні'),
          for (final category in recent) row(category, parentName: parents[category.id]?.name),
        ],
        for (final root in groups) ...[
          _GroupTitle(root.name),
          for (final child in root.children) row(child),
        ],
        if (single.isNotEmpty) ...[
          if (groups.isNotEmpty || recent.isNotEmpty) const _GroupTitle('Без підкатегорій'),
          for (final category in single) row(category),
        ],
      ];
    },
  );
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Semantics(
        header: true,
        child: Text(text, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category, required this.parentName, required this.isSelected});

  final Category category;
  final String? parentName;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      horizontalTitleGap: 12,
      leading: CategoryBadge(category: category),
      title: Text(category.name, style: theme.textTheme.bodyLarge),
      subtitle: parentName == null
          ? null
          : Text(parentName!, style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
      trailing: isSelected ? Icon(Icons.check, color: colors.onSecondaryContainer) : null,
      selected: isSelected,
      selectedTileColor: colors.secondaryContainer,
      onTap: () => Navigator.pop(context, category),
    );
  }
}
