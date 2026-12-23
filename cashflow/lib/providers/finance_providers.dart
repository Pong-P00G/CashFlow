import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/finance_calculations.dart';
import '../models/account.dart';
import '../models/budget.dart';
import '../models/category.dart';
import '../models/enums.dart';
import '../models/savings_goal.dart';
import '../models/transaction.dart';
import 'auth_providers.dart';
import 'core_providers.dart';

// ---------------------------------------------------------------------------
// Accounts
// ---------------------------------------------------------------------------

final accountsControllerProvider =
    AsyncNotifierProvider<AccountsController, List<Account>>(
      AccountsController.new,
    );

class AccountsController extends AsyncNotifier<List<Account>> {
  @override
  Future<List<Account>> build() async {
    if (ref.watch(currentFirebaseUserProvider) == null) return const [];
    return ref.watch(accountServiceProvider).list();
  }

  Future<Account> create({
    required String name,
    required AccountType type,
    required String currencyCode,
    double openingBalance = 0,
    String? color,
    String? icon,
  }) async {
    final created = await ref
        .read(accountServiceProvider)
        .create(
          name: name,
          type: type,
          currencyCode: currencyCode,
          openingBalance: openingBalance,
          color: color,
          icon: icon,
        );
    state = AsyncData([...state.value ?? const <Account>[], created]);
    return created;
  }

  Future<void> delete(int accountId) async {
    await ref.read(accountServiceProvider).delete(accountId);
    final current = state.value ?? const <Account>[];
    state = AsyncData(
      current.where((item) => item.accountId != accountId).toList(),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(accountServiceProvider).list(),
    );
  }
}

final accountsByIdProvider = Provider<Map<int, Account>>((ref) {
  final list = ref.watch(accountsControllerProvider).value ?? const <Account>[];
  return {for (final item in list) item.accountId: item};
});

// ---------------------------------------------------------------------------
// Categories
// ---------------------------------------------------------------------------

final categoriesControllerProvider =
    AsyncNotifierProvider<CategoriesController, List<Category>>(
      CategoriesController.new,
    );

class CategoriesController extends AsyncNotifier<List<Category>> {
  @override
  Future<List<Category>> build() async {
    if (ref.watch(currentFirebaseUserProvider) == null) return const [];
    return ref.watch(categoryServiceProvider).list();
  }

  Future<Category> create({
    required String name,
    required CategoryType type,
    String? icon,
    String? color,
  }) async {
    final created = await ref
        .read(categoryServiceProvider)
        .create(name: name, type: type, icon: icon, color: color);
    state = AsyncData([...state.value ?? const <Category>[], created]);
    return created;
  }

  Future<Category> updateCategory(
    int categoryId, {
    String? name,
    CategoryType? type,
    String? icon,
    String? color,
    bool? isArchived,
  }) async {
    final updated = await ref
        .read(categoryServiceProvider)
        .update(
          categoryId,
          name: name,
          type: type,
          icon: icon,
          color: color,
          isArchived: isArchived,
        );
    final current = state.value ?? const <Category>[];
    state = AsyncData([
      for (final item in current)
        if (item.categoryId == categoryId) updated else item,
    ]);
    return updated;
  }

  Future<void> delete(int categoryId) async {
    await ref.read(categoryServiceProvider).delete(categoryId);
    final current = state.value ?? const <Category>[];
    state = AsyncData(
      current.where((item) => item.categoryId != categoryId).toList(),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(categoryServiceProvider).list(),
    );
  }
}

final categoriesByIdProvider = Provider<Map<int, Category>>((ref) {
  final list =
      ref.watch(categoriesControllerProvider).value ?? const <Category>[];
  return {for (final item in list) item.categoryId: item};
});

// ---------------------------------------------------------------------------
// Transactions
// ---------------------------------------------------------------------------

final transactionsControllerProvider =
    AsyncNotifierProvider<TransactionsController, List<TransactionModel>>(
      TransactionsController.new,
    );

class TransactionsController extends AsyncNotifier<List<TransactionModel>> {
  @override
  Future<List<TransactionModel>> build() async {
    if (ref.watch(currentFirebaseUserProvider) == null) return const [];
    return ref.watch(transactionServiceProvider).list();
  }

  Future<TransactionModel> create(TransactionInput input) async {
    final created = await ref.read(transactionServiceProvider).create(input);
    final current = state.value ?? const <TransactionModel>[];
    state = AsyncData([...current, created]);
    return created;
  }

  Future<TransactionModel> updateTransaction(int id, TransactionInput input) async {
    final updated = await ref
        .read(transactionServiceProvider)
        .update(id, input);
    final current = state.value ?? const <TransactionModel>[];
    state = AsyncData([
      for (final item in current)
        if (item.id == id) updated else item,
    ]);
    return updated;
  }

  Future<void> delete(int id) async {
    await ref.read(transactionServiceProvider).delete(id);
    final current = state.value ?? const <TransactionModel>[];
    state = AsyncData(
      current.where((item) => item.id != id).toList(),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(transactionServiceProvider).list(),
    );
  }
}

/// Newest first.
final sortedTransactionsProvider = Provider<List<TransactionModel>>((ref) {
  final list =
      ref.watch(transactionsControllerProvider).value ??
      const <TransactionModel>[];
  return [...list]
    ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
});

final totalBalanceProvider = Provider<double>((ref) {
  final accounts =
      ref.watch(accountsControllerProvider).value ?? const <Account>[];
  final transactions = ref.watch(sortedTransactionsProvider);
  return totalBalanceOf(accounts, transactions);
});

final accountBalancesProvider = Provider<Map<int, double>>((ref) {
  final accounts =
      ref.watch(accountsControllerProvider).value ?? const <Account>[];
  final transactions = ref.watch(sortedTransactionsProvider);
  return {
    for (final account in accounts)
      account.accountId: balanceForAccount(account, transactions),
  };
});

// ---------------------------------------------------------------------------
// Budgets
// ---------------------------------------------------------------------------

final budgetsControllerProvider =
    AsyncNotifierProvider<BudgetsController, List<Budget>>(
      BudgetsController.new,
    );

class BudgetsController extends AsyncNotifier<List<Budget>> {
  @override
  Future<List<Budget>> build() async {
    if (ref.watch(currentFirebaseUserProvider) == null) return const [];
    return ref.watch(budgetServiceProvider).list();
  }

  Future<Budget> create(BudgetInput input) async {
    final created = await ref.read(budgetServiceProvider).create(input);
    state = AsyncData([...state.value ?? const <Budget>[], created]);
    return created;
  }

  Future<void> delete(int budgetId) async {
    await ref.read(budgetServiceProvider).delete(budgetId);
    final current = state.value ?? const <Budget>[];
    state = AsyncData(
      current.where((item) => item.budgetId != budgetId).toList(),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(budgetServiceProvider).list(),
    );
  }
}

/// Spent amount per budget id for the current period.
final budgetSpentProvider = Provider<Map<int, double>>((ref) {
  final budgets = ref.watch(budgetsControllerProvider).value ?? const <Budget>[];
  final transactions = ref.watch(sortedTransactionsProvider);
  return {
    for (final budget in budgets)
      budget.budgetId: spentForBudget(budget, transactions),
  };
});

// ---------------------------------------------------------------------------
// Savings goals
// ---------------------------------------------------------------------------

final goalsControllerProvider =
    AsyncNotifierProvider<GoalsController, List<SavingsGoal>>(
      GoalsController.new,
    );

class GoalsController extends AsyncNotifier<List<SavingsGoal>> {
  @override
  Future<List<SavingsGoal>> build() async {
    if (ref.watch(currentFirebaseUserProvider) == null) {
      return const <SavingsGoal>[];
    }
    return ref.watch(goalServiceProvider).list();
  }

  Future<SavingsGoal> create(SavingsGoalInput input) async {
    final created = await ref.read(goalServiceProvider).create(input);
    state = AsyncData([...state.value ?? const <SavingsGoal>[], created]);
    return created;
  }

  Future<SavingsGoal> addContribution(
    SavingsGoal goal,
    double amount, {
    String? note,
  }) async {
    final updated = await ref
        .read(goalServiceProvider)
        .addContribution(goal, amount, note: note);
    final current = state.value ?? const <SavingsGoal>[];
    state = AsyncData([
      for (final item in current)
        if (item.goalId == goal.goalId) updated else item,
    ]);
    return updated;
  }

  Future<void> delete(int goalId) async {
    await ref.read(goalServiceProvider).delete(goalId);
    final current = state.value ?? const <SavingsGoal>[];
    state = AsyncData(
      current.where((item) => item.goalId != goalId).toList(),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(goalServiceProvider).list());
  }
}
