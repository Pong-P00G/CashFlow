import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../models/investment.dart';
import 'auth_providers.dart';
import 'core_providers.dart';

/// Local CRUD controller for the signed-in user's investment portfolio.
///
/// There is no server endpoint for investments yet, so holdings are stored as
/// JSON in [SharedPreferences] under a per-user key.
final investmentControllerProvider =
    AsyncNotifierProvider<InvestmentController, List<InvestmentModel>>(
      InvestmentController.new,
    );

class InvestmentController extends AsyncNotifier<List<InvestmentModel>> {
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  static String _storageKey(String uid) => '${AppConfig.investmentsKey}_$uid';

  @override
  Future<List<InvestmentModel>> build() async {
    final user = ref.watch(currentFirebaseUserProvider);
    if (user == null) return const <InvestmentModel>[];
    return _read(user.uid);
  }

  List<InvestmentModel> _read(String uid) {
    final raw = _prefs.getString(_storageKey(uid));
    if (raw == null || raw.isEmpty) return const <InvestmentModel>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <InvestmentModel>[];
      return [
        for (final item in decoded)
          if (item is Map)
            InvestmentModel.fromJson(Map<String, dynamic>.from(item)),
      ];
    } catch (_) {
      // Ignore corrupt local data and start from an empty portfolio.
      return const <InvestmentModel>[];
    }
  }

  Future<void> _write(List<InvestmentModel> investments) async {
    final user = ref.read(currentFirebaseUserProvider);
    if (user == null) return;
    await _prefs.setString(
      _storageKey(user.uid),
      jsonEncode([for (final item in investments) item.toJson()]),
    );
  }

  Future<void> refresh() async {
    final user = ref.read(currentFirebaseUserProvider);
    if (user == null) {
      state = const AsyncData(<InvestmentModel>[]);
      return;
    }
    state = AsyncData(_read(user.uid));
  }

  Future<InvestmentModel> create({
    required String ticker,
    required String name,
    required InvestmentType type,
    required double shares,
    required double buyPrice,
    required double currentPrice,
    required String currency,
    DateTime? addedDate,
    String? note,
  }) async {
    final cleanedNote = note?.trim();
    final created = InvestmentModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      ticker: ticker.trim().toUpperCase(),
      name: name.trim(),
      type: type,
      shares: shares,
      buyPrice: buyPrice,
      currentPrice: currentPrice,
      currency: currency,
      addedDate: addedDate ?? DateTime.now(),
      note: cleanedNote == null || cleanedNote.isEmpty ? null : cleanedNote,
    );
    final next = [...state.value ?? const <InvestmentModel>[], created];
    await _write(next);
    state = AsyncData(next);
    return created;
  }

  Future<InvestmentModel> updateInvestment(InvestmentModel investment) async {
    final current = state.value ?? const <InvestmentModel>[];
    final next = [
      for (final item in current)
        if (item.id == investment.id) investment else item,
    ];
    await _write(next);
    state = AsyncData(next);
    return investment;
  }

  Future<void> delete(String id) async {
    final current = state.value ?? const <InvestmentModel>[];
    final next = current.where((item) => item.id != id).toList();
    await _write(next);
    state = AsyncData(next);
  }
}

/// Current holdings list (empty while loading or signed out).
final investmentsProvider = Provider<List<InvestmentModel>>((ref) {
  return ref.watch(investmentControllerProvider).value ??
      const <InvestmentModel>[];
});

/// Sum of shares × current price across all holdings.
final totalPortfolioValueProvider = Provider<double>((ref) {
  var total = 0.0;
  for (final item in ref.watch(investmentsProvider)) {
    total += item.marketValue;
  }
  return total;
});

/// Sum of (current price − buy price) × shares across all holdings.
final totalGainLossProvider = Provider<double>((ref) {
  var total = 0.0;
  for (final item in ref.watch(investmentsProvider)) {
    total += item.gainLoss;
  }
  return total;
});
