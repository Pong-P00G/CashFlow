import 'package:equatable/equatable.dart';

import '../core/utils/json_utils.dart';
import 'enums.dart';

/// A savings target with the amount saved so far.
class SavingsGoal extends Equatable {
  const SavingsGoal({
    required this.goalId,
    required this.userId,
    required this.goalName,
    required this.targetAmount,
    required this.currentAmount,
    required this.currencyCode,
    required this.targetDate,
    this.linkedAccountId,
    this.status = GoalStatus.active,
  });

  final int goalId;
  final int userId;
  final String goalName;
  final double targetAmount;
  final double currentAmount;
  final String currencyCode;
  final DateTime targetDate;
  final int? linkedAccountId;
  final GoalStatus status;

  double get progress {
    if (targetAmount <= 0) return 0;
    return (currentAmount / targetAmount).clamp(0.0, 1.0);
  }

  double get remaining {
    final value = targetAmount - currentAmount;
    return value < 0 ? 0 : value;
  }

  int get daysLeft {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(targetDate.year, targetDate.month, targetDate.day);
    return target.difference(today).inDays;
  }

  factory SavingsGoal.fromJson(Map<String, dynamic> json) {
    return SavingsGoal(
      goalId: asInt(json['savings_goal_id']),
      userId: asInt(json['user_id']),
      goalName: asString(json['goal_name']),
      targetAmount: asDouble(json['target_amount']),
      currentAmount: asDouble(json['current_amount']),
      currencyCode: asString(json['currency_code'], fallback: 'USD'),
      targetDate: asDateTime(json['target_date']),
      linkedAccountId: asIntOrNull(json['linked_account_id']),
      status: GoalStatus.fromValue(json['status']),
    );
  }

  SavingsGoal copyWith({double? currentAmount, GoalStatus? status}) {
    return SavingsGoal(
      goalId: goalId,
      userId: userId,
      goalName: goalName,
      targetAmount: targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      currencyCode: currencyCode,
      targetDate: targetDate,
      linkedAccountId: linkedAccountId,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [
    goalId,
    userId,
    goalName,
    targetAmount,
    currentAmount,
    currencyCode,
    targetDate,
    linkedAccountId,
    status,
  ];
}

/// Fields sent to POST `/savings-goals`.
class SavingsGoalInput {
  const SavingsGoalInput({
    required this.goalName,
    required this.targetAmount,
    required this.currencyCode,
    required this.targetDate,
    this.currentAmount = 0,
    this.linkedAccountId,
  });

  final String goalName;
  final double targetAmount;
  final double currentAmount;
  final String currencyCode;
  final DateTime targetDate;
  final int? linkedAccountId;

  Map<String, dynamic> toJson() {
    return {
      'goal_name': goalName,
      'target_amount': targetAmount,
      'current_amount': currentAmount,
      'currency_code': currencyCode,
      'target_date': targetDate.toUtc().toIso8601String(),
      'linked_account_id': linkedAccountId,
    };
  }
}
