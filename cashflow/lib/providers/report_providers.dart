import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../models/category.dart';
import '../models/enums.dart';
import '../models/transaction.dart';
import 'finance_providers.dart';

class MonthTotals {
  const MonthTotals({
    required this.month,
    required this.income,
    required this.expense,
  });

  final DateTime month;
  final double income;
  final double expense;

  double get net => income - expense;
}

class MonthSummary {
  const MonthSummary({
    required this.income,
    required this.expense,
    required this.count,
  });

  final double income;
  final double expense;
  final int count;

  double get net => income - expense;
}

class CategorySlice {
  const CategorySlice({
    required this.name,
    required this.amount,
    required this.color,
  });

  final String name;
  final double amount;
  final Color color;
}

MonthSummary _summaryFor(DateTime month, List<TransactionModel> transactions) {
  var income = 0.0;
  var expense = 0.0;
  var count = 0;
  for (final item in transactions) {
    if (item.status == TransactionStatus.failed) continue;
    if (item.transactionDate.year != month.year ||
        item.transactionDate.month != month.month) {
      continue;
    }
    count++;
    if (item.type == TransactionType.income) income += item.amount;
    if (item.type == TransactionType.expense) expense += item.amount;
  }
  return MonthSummary(income: income, expense: expense, count: count);
}

/// Selected month on the Reports screen (first day of month).
final selectedReportMonthProvider =
    NotifierProvider<SelectedReportMonthController, DateTime>(
      SelectedReportMonthController.new,
    );

class SelectedReportMonthController extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  void previousMonth() {
    state = DateTime(state.year, state.month - 1, 1);
  }

  void nextMonth() {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 1);
    final next = DateTime(state.year, state.month + 1, 1);
    if (!next.isAfter(currentMonth)) state = next;
  }

  void currentMonth() {
    final now = DateTime.now();
    state = DateTime(now.year, now.month, 1);
  }
}

final selectedMonthSummaryProvider = Provider<MonthSummary>((ref) {
  final month = ref.watch(selectedReportMonthProvider);
  final transactions = ref.watch(sortedTransactionsProvider);
  return _summaryFor(month, transactions);
});

/// Summary for the current calendar month. Used by the home dashboard.
final currentMonthSummaryProvider = Provider<MonthSummary>((ref) {
  final transactions = ref.watch(sortedTransactionsProvider);
  return _summaryFor(DateTime.now(), transactions);
});

/// Income and expense for the last six months, oldest first.
final monthlyTotalsProvider = Provider<List<MonthTotals>>((ref) {
  final transactions = ref.watch(sortedTransactionsProvider);
  final now = DateTime.now();
  return [
    for (var offset = 5; offset >= 0; offset--)
      () {
        final month = DateTime(now.year, now.month - offset, 1);
        final summary = _summaryFor(month, transactions);
        return MonthTotals(
          month: month,
          income: summary.income,
          expense: summary.expense,
        );
      }(),
  ];
});

/// Category totals for one transaction type in the selected month, largest
/// first, capped at six rows plus an "Other" slice.
List<CategorySlice> _categoryBreakdown({
  required DateTime month,
  required List<TransactionModel> transactions,
  required Map<int, Category> categories,
  required TransactionType type,
  required List<Color> fallbackColors,
}) {
  final totals = <int, double>{};
  for (final item in transactions) {
    if (item.type != type) continue;
    if (item.status == TransactionStatus.failed) continue;
    if (item.transactionDate.year != month.year ||
        item.transactionDate.month != month.month) {
      continue;
    }
    totals[item.categoryId] = (totals[item.categoryId] ?? 0) + item.amount;
  }

  final entries = totals.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  final slices = <CategorySlice>[];
  var swatch = 0;
  for (final entry in entries.take(6)) {
    final Category? category = categories[entry.key];
    final color = category?.color != null
        ? AppColors.fromHex(category!.color)
        : fallbackColors[swatch % fallbackColors.length];
    swatch++;
    slices.add(
      CategorySlice(
        name: category?.categoryName ?? 'Uncategorized',
        amount: entry.value,
        color: color,
      ),
    );
  }

  if (entries.length > 6) {
    final rest = entries.skip(6).fold<double>(0, (sum, e) => sum + e.value);
    slices.add(
      CategorySlice(name: 'Other', amount: rest, color: AppColors.inkSoft),
    );
  }
  return slices;
}

/// Expense totals per category for the selected month, largest first.
final categoryBreakdownProvider = Provider<List<CategorySlice>>((ref) {
  final month = ref.watch(selectedReportMonthProvider);
  final transactions = ref.watch(sortedTransactionsProvider);
  final categories = ref.watch(categoriesByIdProvider);

  return _categoryBreakdown(
    month: month,
    transactions: transactions,
    categories: categories,
    type: TransactionType.expense,
    fallbackColors: const [
      AppColors.iris,
      AppColors.coral,
      AppColors.amber,
      AppColors.sky,
      AppColors.royal,
      AppColors.emerald,
    ],
  );
});

/// Income totals per category for the selected month, largest first.
final incomeBreakdownProvider = Provider<List<CategorySlice>>((ref) {
  final month = ref.watch(selectedReportMonthProvider);
  final transactions = ref.watch(sortedTransactionsProvider);
  final categories = ref.watch(categoriesByIdProvider);

  return _categoryBreakdown(
    month: month,
    transactions: transactions,
    categories: categories,
    type: TransactionType.income,
    fallbackColors: const [
      AppColors.emerald,
      AppColors.royal,
      AppColors.iris,
      AppColors.sky,
      AppColors.amber,
      AppColors.coral,
    ],
  );
});
