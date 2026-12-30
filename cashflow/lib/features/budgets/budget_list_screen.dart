import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';
import '../../core/utils/formatters.dart';
import '../../models/budget.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../core/icons/app_icons.dart';

/// Lists existing budgets with their spent/remaining amounts.
class BudgetListScreen extends ConsumerWidget {
  const BudgetListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgetsState = ref.watch(budgetsControllerProvider);

    return AsyncValueView<List<Budget>>(
      value: budgetsState,
      onRetry: () =>
          ref.read(budgetsControllerProvider.notifier).refresh(),
      builder: (budgets) {
        if (budgets.isEmpty) {
          return EmptyState(
            icon: AppIcons.savings(
              size: 24,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: 'No budgets yet',
            message:
                'Set spending limits for your categories to track progress.',
            actionLabel: 'Create budget',
            onAction: () => context.push('/budgets/create'),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          itemCount: budgets.length,
          itemBuilder: (context, index) {
            final budget = budgets[index];
            return _BudgetCard(budget: budget);
          },
        );
      },
    );
  }
}

class _BudgetCard extends ConsumerWidget {
  const _BudgetCard({required this.budget});

  final Budget budget;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final spent = ref.watch(budgetSpentProvider)[budget.budgetId] ?? 0;
    final categories = ref.watch(categoriesByIdProvider);
    final category = categories[budget.categoryId];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    budget.budgetName,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                Text(
                  Formatters.percent(spent / budget.amount),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              category?.categoryName ?? 'Category',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: budget.amount > 0 ? (spent / budget.amount).clamp(0.0, 1.0) : 0,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Spent ${Formatters.money(spent, currency: budget.currencyCode)}',
                  style: theme.textTheme.bodySmall,
                ),
                Text(
                  'of ${Formatters.money(budget.amount, currency: budget.currencyCode)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}