import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../providers/report_providers.dart';
import '../../providers/settings_providers.dart';
import '../../widgets/charts/expense_pie_chart.dart';
import '../../widgets/charts/income_expense_bar_chart.dart';

/// Reports screen with month selector, summary and charts.
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final monthSummary = ref.watch(selectedMonthSummaryProvider);
    final monthlyTotals = ref.watch(monthlyTotalsProvider);
    final categoryBreakdown = ref.watch(categoryBreakdownProvider);
    final selectedMonth = ref.watch(selectedReportMonthProvider);
    final currency = ref.watch(settingsControllerProvider).currencyCode;

    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Month selector
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: () => ref
                      .read(selectedReportMonthProvider.notifier)
                      .previousMonth(),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Text(
                    Formatters.monthYear(selectedMonth),
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: () =>
                      ref.read(selectedReportMonthProvider.notifier).nextMonth(),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
                TextButton(
                  onPressed: () =>
                      ref.read(selectedReportMonthProvider.notifier).currentMonth(),
                  child: const Text('Current'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),

            // Summary cards
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    title: 'Income',
                    amount: monthSummary.income,
                    currency: currency,
                    color: AppColors.positive,
                    icon: Icons.arrow_drop_up_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryCard(
                    title: 'Expense',
                    amount: monthSummary.expense,
                    currency: currency,
                    color: AppColors.negative,
                    icon: Icons.arrow_drop_down_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),

            // Net
            Row(
              children: [
                Text(
                  'Net',
                  style: theme.textTheme.titleMedium,
                ),
                const Spacer(),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      Formatters.money(monthSummary.net, currency: currency),
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: monthSummary.net >= 0
                            ? AppColors.positive
                            : AppColors.negative,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),

            // Monthly totals bar chart
            Text(
              'Last 6 months',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            IncomeExpenseBarChart(totals: monthlyTotals, currency: currency),
            const SizedBox(height: AppSpacing.xxl),

            // Category breakdown pie chart
            Text(
              'Spending by category',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ExpensePieChart(slices: categoryBreakdown, currency: currency),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.currency,
    required this.color,
    required this.icon,
  });

  final String title;
  final double amount;
  final String currency;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      color: scheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                Formatters.money(amount, currency: currency),
                style: theme.textTheme.titleLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
