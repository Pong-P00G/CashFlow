import '../../models/account.dart';
import '../../models/budget.dart';
import '../../models/enums.dart';
import '../../models/transaction.dart';

/// Sum of expense transactions in [categoryId] between [start] (inclusive)
/// and [end] (exclusive).
double spentInRange({
  required int categoryId,
  required DateTime start,
  required DateTime end,
  required List<TransactionModel> transactions,
}) {
  var total = 0.0;
  for (final item in transactions) {
    if (item.type != TransactionType.expense) continue;
    if (item.categoryId != categoryId) continue;
    if (item.status == TransactionStatus.failed) continue;
    final date = item.transactionDate;
    if (!date.isBefore(start) && date.isBefore(end)) {
      total += item.amount;
    }
  }
  return total;
}

/// The budget period that contains [now].
///
/// Monthly and yearly budgets repeat from their start date, so they keep
/// working after the first period ends.
({DateTime start, DateTime end}) budgetPeriodFor(
  Budget budget, {
  DateTime? now,
}) {
  final current = now ?? DateTime.now();
  final day = DateTime(current.year, current.month, current.day);
  var start = DateTime(
    budget.startDate.year,
    budget.startDate.month,
    budget.startDate.day,
  );

  if (!day.isBefore(start)) {
    for (var guard = 0; guard < 2000; guard++) {
      final end = budget.budgetType.endFor(start);
      if (day.isBefore(end)) return (start: start, end: end);
      start = end;
    }
  }
  return (start: start, end: budget.budgetType.endFor(start));
}

/// Amount spent for a budget in its current period.
double spentForBudget(
  Budget budget,
  List<TransactionModel> transactions, {
  DateTime? now,
}) {
  final period = budgetPeriodFor(budget, now: now);
  return spentInRange(
    categoryId: budget.categoryId,
    start: period.start,
    end: period.end,
    transactions: transactions,
  );
}

/// Current balance of one account: opening balance plus its transactions.
double balanceForAccount(
  Account account,
  List<TransactionModel> transactions,
) {
  var balance = account.openingBalance;
  for (final item in transactions) {
    if (item.status == TransactionStatus.failed) continue;
    switch (item.type) {
      case TransactionType.income:
        if (item.accountId == account.accountId) balance += item.amount;
        break;
      case TransactionType.expense:
        if (item.accountId == account.accountId) balance -= item.amount;
        break;
      case TransactionType.transfer:
        if (item.accountId == account.accountId) balance -= item.amount;
        if (item.destinationAccountId == account.accountId) {
          balance += item.amount;
        }
        break;
    }
  }
  return balance;
}

/// Total balance across all accounts. Transfers do not change the total.
double totalBalanceOf(
  List<Account> accounts,
  List<TransactionModel> transactions,
) {
  var total = 0.0;
  for (final account in accounts) {
    total += balanceForAccount(account, transactions);
  }
  return total;
}
