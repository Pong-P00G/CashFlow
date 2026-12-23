import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../models/budget.dart';
import '../../models/savings_goal.dart';
import '../../providers/finance_providers.dart';
import '../../providers/ui_providers.dart';
import '../../widgets/amount_text.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';

/// Tabbed container for Budgets and Goals (tab persisted via budgetsTabProvider).
class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final budgetsState = ref.watch(budgetsControllerProvider);
    final goalsState = ref.watch(goalsControllerProvider);
    final tabIndex = ref.watch(budgetsTabProvider);

    return DefaultTabController(
      length: 2,
      initialIndex: tabIndex,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Budgets & Goals'),
          bottom: TabBar(
            onTap: (index) =>
                ref.read(budgetsTabProvider.notifier).select(index),
            tabs: const [
              Tab(text: 'Budgets'),
              Tab(text: 'Goals'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            AsyncValueView<List<Budget>>(
              value: budgetsState,
              onRetry: () =>
                  ref.read(budgetsControllerProvider.notifier).refresh(),
              builder: (budgets) {
                if (budgets.isEmpty) {
                  return EmptyState(
                    icon: Icons.savings_outlined,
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
            ),
            AsyncValueView<List<SavingsGoal>>(
              value: goalsState,
              onRetry: () =>
                  ref.read(goalsControllerProvider.notifier).refresh(),
              builder: (goals) {
                if (goals.isEmpty) {
                  return EmptyState(
                    icon: Icons.savings_rounded,
                    title: 'No goals yet',
                    message:
                        'Set a savings target and contribute money to reach it.',
                    actionLabel: 'Create goal',
                    onAction: () => context.push('/goals/create'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  itemCount: goals.length,
                  itemBuilder: (context, index) {
                    final goal = goals[index];
                    return _GoalCard(goal: goal);
                  },
                );
              },
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            if (tabIndex == 0) {
              context.push('/budgets/create');
            } else {
              context.push('/goals/create');
            }
          },
          child: const Icon(Icons.add_rounded),
        ),
      ),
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
    final remaining = budget.amount - spent;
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

class _GoalCard extends ConsumerWidget {
  const _GoalCard({required this.goal});

  final SavingsGoal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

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
                    goal.goalName,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                Text(
                  Formatters.percent(goal.progress),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: goal.progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Saved ${Formatters.money(goal.currentAmount, currency: goal.currencyCode)}',
                  style: theme.textTheme.bodySmall,
                ),
                Text(
                  'of ${Formatters.money(goal.targetAmount, currency: goal.currencyCode)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Target ${Formatters.date(goal.targetDate)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}