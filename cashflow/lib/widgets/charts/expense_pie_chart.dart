import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../providers/report_providers.dart';
import '../amount_text.dart';

/// Donut chart of expenses by category with a legend.
class ExpensePieChart extends StatelessWidget {
  const ExpensePieChart({
    super.key,
    required this.slices,
    required this.currency,
  });

  final List<CategorySlice> slices;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (slices.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            'No expenses in this month.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final total = slices.fold<double>(0, (sum, item) => sum + item.amount);
    final sections = <PieChartSectionData>[];
    for (final slice in slices) {
      final share = total <= 0 ? 0.0 : slice.amount / total;
      sections.add(
        PieChartSectionData(
          value: slice.amount,
          color: slice.color,
          radius: 46,
          title: share >= 0.08 ? Formatters.percent(share) : '',
          titleStyle: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 200,
          child: PieChart(
            PieChartData(
              sections: sections,
              sectionsSpace: 2,
              centerSpaceRadius: 42,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final slice in slices)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: slice.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    slice.name,
                    style: theme.textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                AmountText(
                  amount: slice.amount,
                  currency: currency,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
