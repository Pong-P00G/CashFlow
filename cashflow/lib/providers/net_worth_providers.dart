import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/account.dart';
import 'finance_providers.dart';

/// Assets, liabilities and net worth derived from the user's account balances.
class NetWorthSummary {
  const NetWorthSummary({
    required this.assets,
    required this.liabilities,
    required this.assetAccounts,
    required this.liabilityAccounts,
    required this.balances,
  });

  final double assets;
  final double liabilities;
  final List<Account> assetAccounts;
  final List<Account> liabilityAccounts;
  final Map<int, double> balances;

  double get netWorth => assets - liabilities;
  int get accountCount => assetAccounts.length + liabilityAccounts.length;
}

/// Splits accounts by sign: positive balances are assets, negative balances
/// are liabilities. Lists are sorted by amount, largest first.
final netWorthSummaryProvider = Provider<NetWorthSummary>((ref) {
  final accounts =
      ref.watch(accountsControllerProvider).value ?? const <Account>[];
  final balances = ref.watch(accountBalancesProvider);
  final assetAccounts = <Account>[];
  final liabilityAccounts = <Account>[];
  final resolved = <int, double>{};
  var assets = 0.0;
  var liabilities = 0.0;
  for (final account in accounts) {
    final balance = balances[account.accountId] ?? account.openingBalance;
    resolved[account.accountId] = balance;
    if (balance < 0) {
      liabilityAccounts.add(account);
      liabilities += -balance;
    } else {
      assetAccounts.add(account);
      assets += balance;
    }
  }
  assetAccounts.sort(
    (a, b) =>
        (resolved[b.accountId] ?? 0).compareTo(resolved[a.accountId] ?? 0),
  );
  liabilityAccounts.sort(
    (a, b) =>
        (resolved[a.accountId] ?? 0).compareTo(resolved[b.accountId] ?? 0),
  );
  return NetWorthSummary(
    assets: assets,
    liabilities: liabilities,
    assetAccounts: assetAccounts,
    liabilityAccounts: liabilityAccounts,
    balances: resolved,
  );
});
