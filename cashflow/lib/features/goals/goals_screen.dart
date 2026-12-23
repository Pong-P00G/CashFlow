import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../models/savings_goal.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/amount_text.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import 'goal_form_dialog.dart';

/// Lists savings goals with progress and contribution actions.
class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final goalsState = ref.watch(goalsControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Savings Goals')),
      body: AsyncValueView<List<SavingsGoal>>(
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
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/goals/create'),
        child: const Icon(Icons.add_rounded),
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
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => _contribute(context, ref),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Contribute'),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Delete goal',
                  visualDensity: VisualDensity.compact,
                  iconSize: 20,
                  color: scheme.onSurfaceVariant,
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => _delete(context, ref),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _contribute(BuildContext context, WidgetRef ref) async {
    final amountController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Add contribution'),
          content: TextField(
            controller: amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Amount'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !context.mounted) return;
    final amount = double.tryParse(amountController.text.trim());
    if (amount == null || amount <= 0) {
      showAppSnackBar(context, 'Enter a valid amount', isError: true);
      return;
    }
    try {
      await ref.read(goalsControllerProvider.notifier).addContribution(goal, amount);
      if (!context.mounted) return;
      showAppSnackBar(context, 'Contribution added');
    } catch (_) {
      if (!context.mounted) return;
      showAppSnackBar(context, 'Could not add contribution', isError: true);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete goal?',
      message: 'Delete "${goal.goalName}"?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(goalsControllerProvider.notifier).delete(goal.goalId);
      if (!context.mounted) return;
      showAppSnackBar(context, 'Goal deleted');
    } catch (_) {
      if (!context.mounted) return;
      showAppSnackBar(context, 'Could not delete goal', isError: true);
    }
  }
}