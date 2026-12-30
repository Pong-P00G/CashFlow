import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/enums.dart';
import '../models/workspace.dart';
import '../services/merchant_service.dart';
import 'auth_providers.dart';
import 'core_providers.dart';
import 'finance_providers.dart';

final merchantServiceProvider = Provider<MerchantService>((ref) {
  return MerchantService(ref.watch(apiClientProvider));
});

/// Merchants for the signed-in user with create, update and delete actions.
final merchantsControllerProvider =
    AsyncNotifierProvider<MerchantsController, List<MerchantRecord>>(
      MerchantsController.new,
    );

class MerchantsController extends AsyncNotifier<List<MerchantRecord>> {
  MerchantService get _service => ref.read(merchantServiceProvider);

  @override
  Future<List<MerchantRecord>> build() async {
    if (ref.watch(currentFirebaseUserProvider) == null) return const [];
    return _service.list();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_service.list);
  }

  Future<MerchantRecord> create({
    required String name,
    String? website,
    String? phone,
    String? email,
    String? notes,
    bool isActive = true,
  }) async {
    final created = await _service.create(
      name: name,
      website: website,
      phone: phone,
      email: email,
      notes: notes,
      isActive: isActive,
    );
    state = AsyncData([...state.value ?? const <MerchantRecord>[], created]);
    return created;
  }

  Future<MerchantRecord> updateMerchant(
    int merchantId,
    Map<String, dynamic> fields,
  ) async {
    final updated = await _service.update(merchantId, fields);
    final current = state.value ?? const <MerchantRecord>[];
    state = AsyncData([
      for (final item in current)
        if (item.merchantId == merchantId) updated else item,
    ]);
    return updated;
  }

  Future<void> delete(int merchantId) async {
    await _service.delete(merchantId);
    final current = state.value ?? const <MerchantRecord>[];
    state = AsyncData(
      current.where((item) => item.merchantId != merchantId).toList(),
    );
  }
}

/// Spending totals for one merchant, matched by transaction merchant name.
class MerchantStats {
  const MerchantStats({
    required this.transactionCount,
    required this.totalSpent,
    this.lastTransactionDate,
  });

  final int transactionCount;
  final double totalSpent;
  final DateTime? lastTransactionDate;
}

/// Sums expense transactions for each merchant by matching merchant names.
final merchantStatsProvider = Provider<Map<int, MerchantStats>>((ref) {
  final merchants =
      ref.watch(merchantsControllerProvider).value ??
      const <MerchantRecord>[];
  final transactions = ref.watch(sortedTransactionsProvider);
  final totals = <int, MerchantStats>{};

  for (final merchant in merchants) {
    final key = merchant.name.trim().toLowerCase();
    if (key.isEmpty) {
      totals[merchant.merchantId] = const MerchantStats(
        transactionCount: 0,
        totalSpent: 0,
      );
      continue;
    }
    var spent = 0.0;
    var count = 0;
    DateTime? last;
    for (final tx in transactions) {
      if (tx.status == TransactionStatus.failed) continue;
      final name = (tx.merchantName ?? '').trim().toLowerCase();
      if (name != key) continue;
      count++;
      if (tx.type == TransactionType.expense) spent += tx.amount;
      if (last == null || tx.transactionDate.isAfter(last)) {
        last = tx.transactionDate;
      }
    }
    totals[merchant.merchantId] = MerchantStats(
      transactionCount: count,
      totalSpent: spent,
      lastTransactionDate: last,
    );
  }
  return totals;
});
