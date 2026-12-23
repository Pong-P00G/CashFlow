import 'package:equatable/equatable.dart';

import '../core/utils/json_utils.dart';
import 'enums.dart';

/// Spending limit for one category over a period.
class Budget extends Equatable {
  const Budget({
    required this.budgetId,
    required this.userId,
    required this.categoryId,
    required this.budgetName,
    required this.budgetType,
    required this.amount,
    required this.currencyCode,
    required this.startDate,
    required this.endDate,
    this.rolloverEnabled = false,
  });

  final int budgetId;
  final int userId;
  final int categoryId;
  final String budgetName;
  final BudgetPeriodType budgetType;
  final double amount;
  final String currencyCode;
  final DateTime startDate;
  final DateTime endDate;
  final bool rolloverEnabled;

  factory Budget.fromJson(Map<String, dynamic> json) {
    return Budget(
      budgetId: asInt(json['budget_id']),
      userId: asInt(json['user_id']),
      categoryId: asInt(json['category_id']),
      budgetName: asString(json['budget_name']),
      budgetType: BudgetPeriodType.fromValue(json['budget_type']),
      amount: asDouble(json['amount']),
      currencyCode: asString(json['currency_code'], fallback: 'USD'),
      startDate: asDateTime(json['start_date']),
      endDate: asDateTime(json['end_date']),
      rolloverEnabled: asBool(json['rollover_enabled']),
    );
  }

  bool isActiveOn(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  @override
  List<Object?> get props => [
    budgetId,
    userId,
    categoryId,
    budgetName,
    budgetType,
    amount,
    currencyCode,
    startDate,
    endDate,
    rolloverEnabled,
  ];
}

/// Fields sent to POST `/budgets`.
class BudgetInput {
  const BudgetInput({
    required this.categoryId,
    required this.budgetName,
    required this.budgetType,
    required this.amount,
    required this.currencyCode,
    required this.startDate,
    required this.endDate,
    this.rolloverEnabled = false,
  });

  final int categoryId;
  final String budgetName;
  final BudgetPeriodType budgetType;
  final double amount;
  final String currencyCode;
  final DateTime startDate;
  final DateTime endDate;
  final bool rolloverEnabled;

  Map<String, dynamic> toJson() {
    return {
      'category_id': categoryId,
      'budget_name': budgetName,
      'budget_type': budgetType.value,
      'amount': amount,
      'currency_code': currencyCode,
      'start_date': startDate.toUtc().toIso8601String(),
      'end_date': endDate.toUtc().toIso8601String(),
      'rollover_enabled': rolloverEnabled,
    };
  }
}
