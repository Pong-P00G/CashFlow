import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/category.dart';
import '../../models/enums.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/app_bar_action.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../core/icons/app_icons.dart';
import 'category_dialogs.dart';

/// Lists categories and lets the user add, edit and delete them.
class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  CategoryType? _filter;

  Future<void> _add() async {
    await showCategoryFormDialog(
      context,
      initialType: _filter ?? CategoryType.expense,
    );
  }

  Future<void> _edit(Category category) async {
    await showCategoryFormDialog(context, existing: category);
  }

  Future<void> _delete(Category category) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete category?',
      message:
          'Delete "${category.categoryName}". Transactions that use this '
          'category must be deleted first.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref
          .read(categoriesControllerProvider.notifier)
          .delete(category.categoryId);
      if (!mounted) return;
      showAppSnackBar(context, 'Category deleted');
    } on ApiException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final categoriesState = ref.watch(categoriesControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        actions: [
          AppBarAction(
            icon: Icons.add_rounded,
            tooltip: 'Add category',
            onPressed: _add,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All',
                    selected: _filter == null,
                    onTap: () => setState(() => _filter = null),
                  ),
                  for (final type in CategoryType.values)
                    _FilterChip(
                      label: type.label,
                      selected: _filter == type,
                      onTap: () => setState(() => _filter = type),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: AsyncValueView<List<Category>>(
              value: categoriesState,
              onRetry: () =>
                  ref.read(categoriesControllerProvider.notifier).refresh(),
              builder: (categories) {
                final filtered = _filter == null
                    ? categories
                    : categories
                          .where((item) => item.categoryType == _filter)
                          .toList();
                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: AppIcons.category(
                      size: 34,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: categories.isEmpty
                        ? 'No categories yet'
                        : 'No categories of this type',
                    message:
                        'Categories group your income and expenses so reports '
                        'make sense.',
                    actionLabel: 'Add category',
                    onAction: _add,
                  );
                }
                return ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    28 + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final category = filtered[index];
                    return AppCard(
                      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                      child: Row(
                        children: [
                          CategoryBadge(
                            icon: category.icon,
                            colorHex: category.color,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  category.categoryName,
                                  style: theme.textTheme.titleSmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  category.categoryType.label,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Edit category',
                            iconSize: 20,
                            color: scheme.onSurfaceVariant,
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _edit(category),
                          ),
                          IconButton(
                            tooltip: 'Delete category',
                            iconSize: 20,
                            color: scheme.onSurfaceVariant,
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () => _delete(category),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
