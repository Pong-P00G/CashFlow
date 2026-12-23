import '../core/network/api_client.dart';
import '../core/utils/json_utils.dart';
import '../models/account.dart';
import '../models/enums.dart';

/// REST calls for accounts.
class AccountService {
  AccountService(this._api);

  final ApiClient _api;

  Future<List<Account>> list() async {
    final data = await _api.get('/accounts', query: {'skip': 0, 'limit': 500});
    return asMapList(data).map(Account.fromJson).toList();
  }

  Future<Account> create({
    required String name,
    required AccountType type,
    required String currencyCode,
    double openingBalance = 0,
    String? color,
    String? icon,
  }) async {
    final data = await _api.post(
      '/accounts',
      data: {
        'account_name': name.trim(),
        'account_type': type.value,
        'currency_code': currencyCode,
        'opening_balance': openingBalance,
        if (color != null) 'color': color,
        if (icon != null) 'icon': icon,
      },
    );
    return Account.fromJson(asMap(data));
  }

  Future<void> delete(int accountId) async {
    await _api.delete('/accounts/$accountId');
  }
}
