import '../core/network/api_client.dart';
import '../core/utils/json_utils.dart';
import '../models/budget.dart';

/// REST calls for budgets.
class BudgetService {
  BudgetService(this._api);

  final ApiClient _api;

  Future<List<Budget>> list() async {
    final data = await _api.get('/budgets', query: {'skip': 0, 'limit': 500});
    return asMapList(data).map(Budget.fromJson).toList();
  }

  Future<Budget> create(BudgetInput input) async {
    final data = await _api.post('/budgets', data: input.toJson());
    return Budget.fromJson(asMap(data));
  }

  Future<void> delete(int budgetId) async {
    await _api.delete('/budgets/$budgetId');
  }
}
