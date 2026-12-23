import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../models/enums.dart';
import '../../providers/report_providers.dart';
import '../../widgets/charts/expense_pie_chart.dart';
import '../../widgets/charts/income_expense_bar_chart.dart';

/// Reports screen with month selector, summary and charts.
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final monthSummary = ref.watch(selectedMonthSummaryProvider);
    final monthlyTotals = ref.watch(monthlyTotalsProvider);
    final categoryBreakdown = ref.watch(categoryBreakdownProvider);
    final selectedMonth = ref.watch(selectedReportMonthProvider);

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
                Text(
                  'Month:',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Row(
                    children: [
                      FilledButton.icon(
                        onPressed: () => ref.read(selectedReportMonthProvider.notifier).previousMonth(),
                        icon: const Icon(Icons.chevron_left_rounded),
                        label: const Text('Prev'),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${DateFormat('MMMM yyyy').format(selectedMonth)}',
                        style: theme.textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        onPressed: () => ref.read(selectedReportMonthProvider.notifier).nextMonth(),
                        icon: const Icon(Icons.chevron_right_rounded),
                        label: const Text('Next'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                FilledButton.icon(
                  onPressed: () { final now = DateTime.now(); ref.read(selectedReportMonthProvider.notifier).state = DateTime(now.year, now.month, 1); },
                  icon: const Icon(Icons.calendar_today_rounded),
                  label: const Text('Current'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),

            // Summary cards
            Row(
              children: [
                _SummaryCard(
                  title: 'Income',
                  amount: monthSummary.income,
                  color: AppColors.positive,
                  icon: Icons.arrow_drop_up_rounded,
                ),
                const SizedBox(width: 12),
                _SummaryCard(
                  title: 'Expense',
                  amount: monthSummary.expense,
                  color: AppColors.negative,
                  icon: Icons.arrow_drop_down_rounded,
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
                Text(
                  Formatters.money(monthSummary.net, currency: 'USD'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: monthSummary.net >= 0 ? AppColors.positive : AppColors.negative,
                    fontWeight: FontWeight.w600,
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
            IncomeExpenseBarChart(totals: monthlyTotals, currency: 'USD'),
            const SizedBox(height: AppSpacing.xxl),

            // Category breakdown pie chart
            Text(
              'Spending by category',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ExpensePieChart(slices: categoryBreakdown, currency: 'USD'),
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
    required this.color,
    required this.icon,
  });

  final String title;
  final double amount;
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
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              Formatters.money(amount, currency: 'USD'),
              style: theme.textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}