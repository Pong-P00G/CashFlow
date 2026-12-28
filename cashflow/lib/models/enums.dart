import 'package:material_ui/material_ui.dart';

/// Enums that mirror the API string values.
///
/// The API uses lowercase values such as `expense` and `monthly`.

enum TransactionType {
  income('income', 'Income'),
  expense('expense', 'Expense'),
  transfer('transfer', 'Transfer');

  const TransactionType(this.value, this.label);
  final String value;
  final String label;

  static TransactionType fromValue(dynamic value) {
    final text = value?.toString();
    for (final item in values) {
      if (item.value == text) return item;
    }
    return TransactionType.expense;
  }
}

enum TransactionStatus {
  pending('pending', 'Pending'),
  posted('posted', 'Posted'),
  failed('failed', 'Failed');

  const TransactionStatus(this.value, this.label);
  final String value;
  final String label;

  static TransactionStatus fromValue(dynamic value) {
    final text = value?.toString();
    for (final item in values) {
      if (item.value == text) return item;
    }
    return TransactionStatus.posted;
  }
}

enum PaymentMethod {
  cash('cash', 'Cash', Icons.payments_outlined),
  creditCard('credit_card', 'Credit card', Icons.credit_card_outlined),
  debitCard('debit_card', 'Debit card', Icons.credit_card_outlined),
  bankTransfer('bank_transfer', 'Bank transfer', Icons.account_balance_outlined),
  mobileMoney('mobile_money', 'Mobile money', Icons.phone_android_outlined),
  other('other', 'Other', Icons.more_horiz_rounded);

  const PaymentMethod(this.value, this.label, this.icon);
  final String value;
  final String label;
  final IconData icon;

  static PaymentMethod fromValue(dynamic value) {
    final text = value?.toString();
    for (final item in values) {
      if (item.value == text) return item;
    }
    return PaymentMethod.cash;
  }
}

enum CategoryType {
  income('income', 'Income'),
  expense('expense', 'Expense'),
  transfer('transfer', 'Transfer');

  const CategoryType(this.value, this.label);
  final String value;
  final String label;

  static CategoryType fromValue(dynamic value) {
    final text = value?.toString();
    for (final item in values) {
      if (item.value == text) return item;
    }
    return CategoryType.expense;
  }
}

enum AccountType {
  cash('cash', 'Cash', Icons.account_balance_wallet_outlined),
  bank('bank', 'Bank', Icons.account_balance_outlined),
  creditCard('credit_card', 'Credit card', Icons.credit_card_outlined),
  wallet('wallet', 'Wallet', Icons.wallet_outlined),
  other('other', 'Other', Icons.savings_outlined);

  const AccountType(this.value, this.label, this.icon);
  final String value;
  final String label;
  final IconData icon;

  static AccountType fromValue(dynamic value) {
    final text = value?.toString();
    for (final item in values) {
      if (item.value == text) return item;
    }
    return AccountType.cash;
  }
}

enum BudgetPeriodType {
  daily('daily', 'Daily'),
  weekly('weekly', 'Weekly'),
  monthly('monthly', 'Monthly'),
  yearly('yearly', 'Yearly');

  const BudgetPeriodType(this.value, this.label);
  final String value;
  final String label;

  static BudgetPeriodType fromValue(dynamic value) {
    final text = value?.toString();
    for (final item in values) {
      if (item.value == text) return item;
    }
    return BudgetPeriodType.monthly;
  }

  /// End date for a period that starts at [start].
  DateTime endFor(DateTime start) {
    switch (this) {
      case BudgetPeriodType.daily:
        return start.add(const Duration(days: 1));
      case BudgetPeriodType.weekly:
        return start.add(const Duration(days: 7));
      case BudgetPeriodType.monthly:
        return DateTime(start.year, start.month + 1, start.day);
      case BudgetPeriodType.yearly:
        return DateTime(start.year + 1, start.month, start.day);
    }
  }
}

enum GoalStatus {
  active('active', 'Active'),
  completed('completed', 'Completed'),
  paused('paused', 'Paused'),
  cancelled('cancelled', 'Cancelled');

  const GoalStatus(this.value, this.label);
  final String value;
  final String label;

  static GoalStatus fromValue(dynamic value) {
    final text = value?.toString();
    for (final item in values) {
      if (item.value == text) return item;
    }
    return GoalStatus.active;
  }
}
