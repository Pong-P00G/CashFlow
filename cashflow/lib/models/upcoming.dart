import 'dart:math' as math;

import 'enums.dart';

/// Frequency values accepted by `/bills`.
enum BillFrequency {
  once('once', 'One time'),
  weekly('weekly', 'Weekly'),
  monthly('monthly', 'Monthly'),
  yearly('yearly', 'Yearly');

  const BillFrequency(this.value, this.label);

  final String value;
  final String label;

  static BillFrequency fromValue(String? value) {
    for (final item in values) {
      if (item.value == value) return item;
    }
    return BillFrequency.monthly;
  }

  DateTime advance(DateTime date, {int count = 1}) {
    switch (this) {
      case BillFrequency.once:
        return date;
      case BillFrequency.weekly:
        return DateTime(date.year, date.month, date.day + 7 * count);
      case BillFrequency.monthly:
        return addMonthsClamped(date, count);
      case BillFrequency.yearly:
        return addMonthsClamped(date, count * 12);
    }
  }
}

/// Frequency values accepted by `/recurring-transactions`.
enum RecurringFrequency {
  daily('daily', 'Daily'),
  weekly('weekly', 'Weekly'),
  monthly('monthly', 'Monthly'),
  yearly('yearly', 'Yearly');

  const RecurringFrequency(this.value, this.label);

  final String value;
  final String label;

  static RecurringFrequency fromValue(String? value) {
    for (final item in values) {
      if (item.value == value) return item;
    }
    return RecurringFrequency.monthly;
  }

  DateTime advance(DateTime date, {int interval = 1}) {
    switch (this) {
      case RecurringFrequency.daily:
        return DateTime(date.year, date.month, date.day + interval);
      case RecurringFrequency.weekly:
        return DateTime(date.year, date.month, date.day + 7 * interval);
      case RecurringFrequency.monthly:
        return addMonthsClamped(date, interval);
      case RecurringFrequency.yearly:
        return addMonthsClamped(date, interval * 12);
    }
  }
}

/// Adds [months] to [date] while clamping the day to the target month's end.
DateTime addMonthsClamped(DateTime date, int months) {
  final monthIndex = date.year * 12 + (date.month - 1) + months;
  final year = monthIndex ~/ 12;
  final month = monthIndex % 12 + 1;
  final lastDay = DateTime(year, month + 1, 0).day;
  final day = math.min(date.day, lastDay);
  return DateTime(
    year,
    month,
    day,
    date.hour,
    date.minute,
    date.second,
    date.millisecond,
    date.microsecond,
  );
}

/// Human-friendly type label for a recurring transaction type string.
String recurringTypeLabel(String value) {
  return TransactionType.fromValue(value).label;
}
