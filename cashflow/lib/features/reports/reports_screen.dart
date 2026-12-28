import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../providers/report_providers.dart';
import '../../providers/settings_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/charts/expense_pie_chart.dart';
import '../../widgets/charts/income_expense_bar_chart.dart';

enum _BreakdownKind { expenses, income }

/// Insights screen with month selector, monthly summary, category breakdown
/// donut and a six-month income/expense bar chart.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  _BreakdownKind _kind = _BreakdownKind.expenses;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final monthSummary = ref.watch(selectedMonthSummaryProvider);
    final monthlyTotals = ref.watch(monthlyTotalsProvider);
    final categoryBreakdown = ref.watch(categoryBreakdownProvider);
    final incomeBreakdown = ref.watch(incomeBreakdownProvider);
    final selectedMonth = ref.watch(selectedReportMonthProvider);
    final currency = ref.watch(settingsControllerProvider).currencyCode;
    final now = DateTime.now();
    final isCurrentMonth =
        selectedMonth.year == now.year && selectedMonth.month == now.month;
    final monthController = ref.read(selectedReportMonthProvider.notifier);
    final isExpenses = _kind == _BreakdownKind.expenses;

    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          28 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Month selector
            Row(
              children: [
                _MonthNavButton(
                  tooltip: 'Previous month',
                  icon: Icons.chevron_left_rounded,
                  onPressed: monthController.previousMonth,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    Formatters.monthYear(selectedMonth),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (!isCurrentMonth)
                  TextButton(
                    onPressed: monthController.currentMonth,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Current'),
                  ),
                const SizedBox(width: 4),
                _MonthNavButton(
                  tooltip: 'Next month',
                  icon: Icons.chevron_right_rounded,
                  onPressed: isCurrentMonth ? null : monthController.nextMonth,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // Summary card
            AppCard(
              borderRadius: BorderRadius.circular(26),
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _SummaryMetric(
                          title: 'Income',
                          amount: monthSummary.income,
                          currency: currency,
                          color: scheme.positive,
                          background: scheme.positiveSoft,
                          icon: Icons.south_west_rounded,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _SummaryMetric(
                          title: 'Expenses',
                          amount: monthSummary.expense,
                          currency: currency,
                          color: scheme.negative,
                          background: scheme.negativeSoft,
                          icon: Icons.north_east_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: monthSummary.net >= 0
                          ? scheme.positiveSoft
                          : scheme.negativeSoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color:
                                (monthSummary.net >= 0
                                        ? scheme.positive
                                        : scheme.negative)
                                    .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            monthSummary.net >= 0
                                ? Icons.trending_up_rounded
                                : Icons.trending_down_rounded,
                            size: 19,
                            color: monthSummary.net >= 0
                                ? scheme.positive
                                : scheme.negative,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Net this month',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 1),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  Formatters.money(
                                    monthSummary.net,
                                    currency: currency,
                                    alwaysShowSign: true,
                                  ),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: monthSummary.net >= 0
                                        ? scheme.positive
                                        : scheme.negative,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: AppTypography.tabularFigures,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Category breakdown card
            AppCard(
              borderRadius: BorderRadius.circular(26),
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Category breakdown',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isExpenses
                        ? 'See where your spending went this month.'
                        : 'See where your income came from this month.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _BreakdownToggle(
                    kind: _kind,
                    onChanged: (kind) => setState(() => _kind = kind),
                  ),
                  const SizedBox(height: 16),
                  ExpensePieChart(
                    slices: isExpenses ? categoryBreakdown : incomeBreakdown,
                    currency: currency,
                    centerLabel: isExpenses ? 'Total spent' : 'Total income',
                    emptyMessage: isExpenses
                        ? 'No expenses in this month.'
                        : 'No income in this month.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Six month trend card
            AppCard(
              borderRadius: BorderRadius.circular(26),
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Last 6 months',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const IncomeExpenseLegend(),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Income vs expenses trend',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  IncomeExpenseBarChart(
                    totals: monthlyTotals,
                    currency: currency,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _MonthNavButton extends StatelessWidget {
  const _MonthNavButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: enabled
            ? scheme.surface
            : scheme.surface.withValues(alpha: 0.55),
        shape: CircleBorder(side: BorderSide(color: scheme.outlineVariant)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              icon,
              size: 22,
              color: enabled
                  ? scheme.onSurface
                  : scheme.onSurfaceVariant.withValues(alpha: 0.35),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.title,
    required this.amount,
    required this.currency,
    required this.color,
    required this.background,
    required this.icon,
  });

  final String title;
  final double amount;
  final String currency;
  final Color color;
  final Color background;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            Formatters.money(amount, currency: currency),
            style: theme.textTheme.titleLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTypography.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

class _BreakdownToggle extends StatelessWidget {
  const _BreakdownToggle({required this.kind, required this.onChanged});

  final _BreakdownKind kind;
  final ValueChanged<_BreakdownKind> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TogglePill(
              label: 'Expenses',
              selected: kind == _BreakdownKind.expenses,
              onTap: () => onChanged(_BreakdownKind.expenses),
            ),
          ),
          Expanded(
            child: _TogglePill(
              label: 'Income',
              selected: kind == _BreakdownKind.income,
              onTap: () => onChanged(_BreakdownKind.income),
            ),
          ),
        ],
      ),
    );
  }
}

class _TogglePill extends StatelessWidget {
  const _TogglePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          color: selected ? scheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Center(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
