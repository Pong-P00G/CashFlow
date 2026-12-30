import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/account.dart';
import '../models/enums.dart';
import 'core_providers.dart';

/// Locally remembered choices for the quick-add transaction flow.
///
/// Only low-risk fields are remembered automatically: the last account and
/// the payment method used with each account. Category is intentionally never
/// guessed here because budgets depend on it being an explicit choice.
class TransactionDefaults {
  TransactionDefaults(this._prefs);

  static const _lastAccountKey = 'transaction_last_account_id';
  static const _paymentPrefix = 'transaction_payment_method_';

  final SharedPreferences _prefs;

  int? lastAccountId() {
    final value = _prefs.getInt(_lastAccountKey);
    return value == null || value <= 0 ? null : value;
  }

  PaymentMethod? lastPaymentMethod(int accountId) {
    final value = _prefs.getString('$_paymentPrefix$accountId');
    for (final method in PaymentMethod.values) {
      if (method.value == value) return method;
    }
    return null;
  }

  /// Remembered payment method for [account], or a sensible first guess based
  /// on the account type.
  PaymentMethod defaultPaymentFor(Account? account) {
    if (account == null) return PaymentMethod.cash;
    return lastPaymentMethod(account.accountId) ??
        switch (account.accountType) {
          AccountType.cash => PaymentMethod.cash,
          AccountType.bank => PaymentMethod.bankTransfer,
          AccountType.creditCard => PaymentMethod.creditCard,
          AccountType.wallet => PaymentMethod.mobileMoney,
          AccountType.other => PaymentMethod.other,
        };
  }

  Future<void> remember({
    required int accountId,
    required PaymentMethod paymentMethod,
  }) async {
    await _prefs.setInt(_lastAccountKey, accountId);
    await _prefs.setString('$_paymentPrefix$accountId', paymentMethod.value);
  }
}

final transactionDefaultsProvider = Provider<TransactionDefaults>((ref) {
  return TransactionDefaults(ref.watch(sharedPreferencesProvider));
});
