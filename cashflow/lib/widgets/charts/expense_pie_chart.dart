import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../providers/report_providers.dart';

/// Thick donut chart with a centered total and category rows with share bars.
class ExpensePieChart extends StatelessWidget {
  const ExpensePieChart({
    super.key,
    required this.slices,
    required this.currency,
    this.centerLabel = 'Total spent',
    this.emptyMessage = 'No expenses in this month.',
  });

  final List<CategorySlice> slices;
  final String currency;
  final String centerLabel;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (slices.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 26),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.donut_large_rounded,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                  size: 26,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                emptyMessage,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final isDark = scheme.brightness == Brightness.dark;
    Color sliceColor(Color color) =>
        isDark ? AppColors.forDarkSurface(color) : color;
    final total = slices.fold<double>(0, (sum, item) => sum + item.amount);
    final sections = <PieChartSectionData>[
      for (final slice in slices)
        PieChartSectionData(
          value: slice.amount <= 0 ? 0 : slice.amount,
          color: sliceColor(slice.color),
          radius: 27,
          title: '',
        ),
    ];

    return Column(
      children: [
        SizedBox(
          height: 198,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sections: sections,
                  sectionsSpace: 3,
                  centerSpaceRadius: 67,
                  startDegreeOffset: -90,
                  borderData: FlBorderData(show: false),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 56),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      centerLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                    SizedBox(
                      width: 112,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          Formatters.money(total, currency: currency),
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < slices.length; i++)
          _CategoryRow(
            slice: slices[i],
            share: total <= 0 ? 0 : slices[i].amount / total,
            currency: currency,
            isLast: i == slices.length - 1,
          ),
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.slice,
    required this.share,
    required this.currency,
    required this.isLast,
  });

  final CategorySlice slice;
  final double share;
  final String currency;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final progress = share.clamp(0.0, 1.0);
    final sliceColor = scheme.brightness == Brightness.dark
        ? AppColors.forDarkSurface(slice.color)
        : slice.color;

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: sliceColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  slice.name,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                Formatters.percent(share),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                Formatters.money(slice.amount, currency: currency),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: scheme.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation<Color>(sliceColor),
            ),
          ),
        ],
      ),
    );
  }
}
