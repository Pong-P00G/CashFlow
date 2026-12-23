import '../core/network/api_client.dart';
import '../core/utils/json_utils.dart';
import '../models/transaction.dart';

/// REST calls for transactions (`/transections` in the API).
class TransactionService {
  TransactionService(this._api);

  final ApiClient _api;

  Future<List<TransactionModel>> list() async {
    final data = await _api.get(
      '/transections',
      query: {'skip': 0, 'limit': 500},
    );
    return asMapList(data).map(TransactionModel.fromJson).toList();
  }

  Future<TransactionModel> create(TransactionInput input) async {
    final data = await _api.post('/transections', data: input.toJson());
    return TransactionModel.fromJson(asMap(data));
  }

  Future<TransactionModel> update(int id, TransactionInput input) async {
    final data = await _api.patch('/transections/$id', data: input.toJson());
    return TransactionModel.fromJson(asMap(data));
  }

  Future<void> delete(int id) async {
    await _api.delete('/transections/$id');
  }
}
