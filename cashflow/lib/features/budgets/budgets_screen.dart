import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/icons/app_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../models/budget.dart';
import '../../models/enums.dart';
import '../../models/savings_goal.dart';
import '../../models/workspace.dart';
import '../../providers/finance_providers.dart';
import '../../providers/settings_providers.dart';
import '../../providers/upcoming_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/brand_backdrop.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/section_header.dart';

/// "My Plan" screen combining savings goals and budgets in one overview.
class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgetsState = ref.watch(budgetsControllerProvider);
    final goalsState = ref.watch(goalsControllerProvider);
    final billsState = ref.watch(billsControllerProvider);
    final recurringState = ref.watch(recurringControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My Plan')),
      body: AsyncValueView<List<Budget>>(
        value: budgetsState,
        onRetry: () => ref.read(budgetsControllerProvider.notifier).refresh(),
        builder: (budgets) => AsyncValueView<List<SavingsGoal>>(
          value: goalsState,
          onRetry: () => ref.read(goalsControllerProvider.notifier).refresh(),
          builder: (goals) => RefreshIndicator(
            onRefresh: () async {
              await Future.wait([
                ref.read(budgetsControllerProvider.notifier).refresh(),
                ref.read(goalsControllerProvider.notifier).refresh(),
                ref.read(billsControllerProvider.notifier).refresh(),
                ref.read(recurringControllerProvider.notifier).refresh(),
              ]);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                28 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                _PlanHero(
                  goals: goals,
                  onCreateGoal: () => context.push('/goals/create'),
                ),
                const SizedBox(height: 24),
                SectionHeader(
                  title: 'Upcoming bills',
                  actionLabel: 'Manage',
                  onAction: () => context.push('/upcoming'),
                ),
                const SizedBox(height: 10),
                _UpcomingPlanPreview(
                  billsState: billsState,
                  recurringState: recurringState,
                  onOpen: () => context.push('/upcoming'),
                ),
                const SizedBox(height: 24),
                SectionHeader(
                  title: 'Savings goals',
                  actionLabel: 'Add goal',
                  onAction: () => context.push('/goals/create'),
                ),
                const SizedBox(height: 10),
                if (goals.isEmpty)
                  _EmptyPlanCard(
                    icon: Icons.savings_rounded,
                    title: 'No goals yet',
                    message: 'Create a savings target and add contributions as you go.',
                    color: Theme.of(context).colorScheme.accent,
                  )
                else
                  for (final goal in goals)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _GoalCard(goal: goal),
                    ),
                const SizedBox(height: 12),
                SectionHeader(
                  title: 'Budgets',
                  actionLabel: 'Add budget',
                  onAction: () => context.push('/budgets/create'),
                ),
                const SizedBox(height: 10),
                if (budgets.isEmpty)
                  _EmptyPlanCard(
                    icon: Icons.donut_large_rounded,
                    title: 'No budgets yet',
                    message: 'Set spending limits for your categories to track progress.',
                    color: Theme.of(context).colorScheme.negative,
                  )
                else
                  for (final budget in budgets)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _BudgetCard(budget: budget),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanHero extends StatelessWidget {
  const _PlanHero({required this.goals, required this.onCreateGoal});

  final List<SavingsGoal> goals;
  final VoidCallback onCreateGoal;

  SavingsGoal? get _featuredGoal {
    for (final goal in goals) {
      if (goal.status == GoalStatus.active) return goal;
    }
    return goals.isEmpty ? null : goals.first;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final featured = _featuredGoal;

    return HeroBackdrop(
      gradient: AppColors.heroGradient,
      borderRadius: BorderRadius.circular(28),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: featured == null
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _HeroEyebrow(label: 'MY PLAN'),
                  const SizedBox(height: 16),
                  Text(
                    'Turn plans into progress',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create a savings goal and watch every contribution add up.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.78),
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: onCreateGoal,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.ink,
                      minimumSize: const Size(0, 46),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      shape: const StadiumBorder(),
                      textStyle: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 19),
                    label: const Text('Create a goal'),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const _HeroEyebrow(label: 'TOP GOAL'),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                        ),
                        child: Text(
                          Formatters.percent(featured.progress),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          featured.goalName,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: const Icon(
                          Icons.flag_rounded,
                          color: Colors.white,
                          size: 23,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: featured.progress,
                      minHeight: 9,
                      backgroundColor: Colors.white.withValues(alpha: 0.22),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Saved ${Formatters.money(featured.currentAmount, currency: featured.currencyCode)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            'of ${Formatters.money(featured.targetAmount, currency: featured.currencyCode)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.74),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.event_rounded,
                        size: 15,
                        color: Colors.white.withValues(alpha: 0.74),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _goalTimeline(featured),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.78),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  static String _goalTimeline(SavingsGoal goal) {
    if (goal.progress >= 1) {
      return 'Goal reached · ${Formatters.date(goal.targetDate)}';
    }
    if (goal.daysLeft < 0) {
      return 'Target date passed · ${Formatters.date(goal.targetDate)}';
    }
    if (goal.daysLeft == 0) return 'Due today';
    return '${goal.daysLeft} days left · ${Formatters.date(goal.targetDate)}';
  }
}

class _HeroEyebrow extends StatelessWidget {
  const _HeroEyebrow({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.amberBright,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalCard extends ConsumerWidget {
  const _GoalCard({required this.goal});

  final SavingsGoal goal;

  static Color _accentFor(ColorScheme scheme, int goalId) {
    final colors = <Color>[
      scheme.accent,
      scheme.positive,
      scheme.info,
      scheme.warning,
    ];
    return colors[goalId.abs() % colors.length];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = _accentFor(scheme, goal.goalId);

    return AppCard(
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(Icons.flag_rounded, color: accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.goalName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _meta(goal),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Delete goal',
                iconSize: 20,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => _deleteGoal(context, ref, goal),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                'Saved',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Text(
                Formatters.percent(goal.progress),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AppProgressBar(value: goal.progress, color: accent, height: 8),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        Formatters.money(
                          goal.currentAmount,
                          currency: goal.currencyCode,
                        ),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'of ${Formatters.money(goal.targetAmount, currency: goal.currencyCode)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _PillActionButton(
                label: 'Contribute',
                icon: Icons.add_rounded,
                color: accent,
                onTap: () => _contribute(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _meta(SavingsGoal goal) {
    if (goal.status == GoalStatus.completed || goal.progress >= 1) {
      return 'Completed · ${Formatters.date(goal.targetDate)}';
    }
    if (goal.status == GoalStatus.paused) return 'Paused';
    if (goal.status == GoalStatus.cancelled) return 'Cancelled';
    if (goal.daysLeft < 0) {
      return 'Past target · ${Formatters.date(goal.targetDate)}';
    }
    if (goal.daysLeft == 0) return 'Due today';
    return '${goal.daysLeft} days left · ${Formatters.date(goal.targetDate)}';
  }

  Future<void> _contribute(BuildContext context, WidgetRef ref) async {
    final amount = await showDialog<double>(
      context: context,
      builder: (_) => _ContributionDialog(goal: goal),
    );
    if (amount == null || !context.mounted) return;
    try {
      await ref
          .read(goalsControllerProvider.notifier)
          .addContribution(goal, amount);
      if (!context.mounted) return;
      showAppSnackBar(context, 'Contribution added');
    } catch (_) {
      if (!context.mounted) return;
      showAppSnackBar(context, 'Could not add contribution', isError: true);
    }
  }

  Future<void> _deleteGoal(
    BuildContext context,
    WidgetRef ref,
    SavingsGoal goal,
  ) async {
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

class _ContributionDialog extends StatefulWidget {
  const _ContributionDialog({required this.goal});

  final SavingsGoal goal;

  @override
  State<_ContributionDialog> createState() => _ContributionDialogState();
}

class _ContributionDialogState extends State<_ContributionDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final amount = double.tryParse(_controller.text.trim().replaceAll(',', ''));
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Enter an amount greater than zero.');
      return;
    }
    Navigator.of(context).pop(amount);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AlertDialog(
      title: const Text('Add contribution'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Put money toward "${widget.goal.goalName}".',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: InputDecoration(
              labelText: 'Amount',
              hintText: '0.00',
              prefixIcon: const Icon(Icons.savings_outlined, size: 20),
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            minimumSize: const Size(88, 44),
            shape: const StadiumBorder(),
          ),
          child: const Text('Add'),
        ),
      ],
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
    final category = ref.watch(categoriesByIdProvider)[budget.categoryId];
    final ratio = budget.amount > 0 ? spent / budget.amount : 0.0;
    final progress = ratio.clamp(0.0, 1.0);
    final isOver = ratio > 1;
    final isNear = !isOver && ratio >= 0.8;
    final rawCategoryColor = AppColors.fromHex(
      category?.color,
      fallback: scheme.primary,
    );
    final categoryColor = scheme.brightness == Brightness.dark
        ? AppColors.forDarkSurface(rawCategoryColor)
        : rawCategoryColor;
    final progressColor = isOver
        ? scheme.negative
        : isNear
        ? scheme.warning
        : categoryColor;
    final remaining = budget.amount - spent;

    return AppCard(
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoryBadge(
                icon: category?.icon,
                colorHex: category?.color,
                size: 36,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      budget.budgetName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${category?.categoryName ?? 'Category'} · ${budget.budgetType.label}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Delete budget',
                iconSize: 20,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => _deleteBudget(context, ref),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${Formatters.money(spent, currency: budget.currencyCode)} spent',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isOver ? scheme.negative : scheme.onSurface,
                    fontFeatures: AppTypography.tabularFigures,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${Formatters.percent(ratio)} of ${Formatters.money(budget.amount, currency: budget.currencyCode)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          AppProgressBar(value: progress, color: progressColor, height: 8),
          const SizedBox(height: 8),
          Text(
            isOver
                ? 'Over budget by ${Formatters.money(-remaining, currency: budget.currencyCode)}'
                : '${Formatters.money(remaining, currency: budget.currencyCode)} remaining',
            style: theme.textTheme.labelSmall?.copyWith(
              color: isOver
                  ? scheme.negative
                  : isNear
                  ? scheme.warning
                  : scheme.onSurfaceVariant,
              fontWeight: isOver || isNear ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteBudget(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete budget?',
      message: 'Delete "${budget.budgetName}"?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref
          .read(budgetsControllerProvider.notifier)
          .delete(budget.budgetId);
      if (!context.mounted) return;
      showAppSnackBar(context, 'Budget deleted');
    } catch (_) {
      if (!context.mounted) return;
      showAppSnackBar(context, 'Could not delete budget', isError: true);
    }
  }
}

class _PillActionButton extends StatelessWidget {
  const _PillActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: color.withValues(alpha: 0.10),
      shape: StadiumBorder(
        side: BorderSide(color: color.withValues(alpha: 0.24)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyPlanCard extends StatelessWidget {
  const _EmptyPlanCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UpcomingPlanPreview extends ConsumerWidget {
  const _UpcomingPlanPreview({
    required this.billsState,
    required this.recurringState,
    required this.onOpen,
  });

  final AsyncValue<List<BillRecord>> billsState;
  final AsyncValue<List<RecurringTransactionRecord>> recurringState;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final currency = ref.watch(settingsControllerProvider).currencyCode;

    if (billsState.isLoading && recurringState.isLoading) {
      return AppCard(
        borderRadius: BorderRadius.circular(24),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Text(
              'Loading upcoming bills…',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    final bills = (billsState.value ?? const <BillRecord>[])
        .where((bill) => bill.status == 'active')
        .toList()
      ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    final recurring = recurringState.value ?? const <RecurringTransactionRecord>[];

    if (bills.isEmpty && recurring.isEmpty) {
      final hasError = billsState.hasError || recurringState.hasError;
      return AppCard(
        borderRadius: BorderRadius.circular(24),
        padding: const EdgeInsets.all(16),
        onTap: onOpen,
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: scheme.primarySoft,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Center(
                child: AppIcons.calendar(size: 21, color: scheme.secondary),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasError ? 'Upcoming unavailable' : 'No bills scheduled',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hasError
                        ? 'Open Upcoming & Recurring to retry.'
                        : 'Add rent, utilities or subscriptions to plan ahead.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AppIcons.chevronRight(size: 16, color: scheme.onSurfaceVariant),
          ],
        ),
      );
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final upcoming = bills.take(3).toList();
    final dueSoon = bills.where((bill) {
      final due = DateTime(
        bill.nextDueDate.year,
        bill.nextDueDate.month,
        bill.nextDueDate.day,
      );
      return due.difference(today).inDays <= 30;
    }).fold<double>(0, (sum, bill) => sum + bill.expectedAmount);

    return AppCard(
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Due in the next 30 days',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        Formatters.money(dueSoon, currency: currency),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (recurring.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.accentSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${recurring.length} recurring',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.secondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (upcoming.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (var i = 0; i < upcoming.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [
                    AppIcons.bill(
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            upcoming[i].name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 1),
                          Text(
                            _previewDueLabel(upcoming[i].nextDueDate),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      Formatters.money(
                        upcoming[i].expectedAmount,
                        currency: upcoming[i].currencyCode,
                      ),
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppTypography.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'Open plan',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.arrow_forward_rounded,
                size: 14,
                color: scheme.secondary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _previewDueLabel(DateTime rawDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(rawDate.year, rawDate.month, rawDate.day);
    final days = due.difference(today).inDays;
    if (days < 0) {
      final overdue = -days;
      return overdue == 1 ? 'Overdue by 1 day' : 'Overdue by $overdue days';
    }
    if (days == 0) return 'Due today';
    if (days == 1) return 'Due tomorrow';
    return 'Due in $days days · ${Formatters.date(due)}';
  }
}
