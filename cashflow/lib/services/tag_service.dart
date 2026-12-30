import '../core/network/api_client.dart';
import '../core/utils/json_utils.dart';
import '../models/workspace.dart';

/// REST calls for tags and transaction-tag links.
class TagService {
  TagService(this._api);

  final ApiClient _api;

  Future<TagRecord> create(String name, {String? color}) async {
    final data = await _api.post(
      '/tags',
      data: {'tag_name': name, 'color': ?color},
    );
    return TagRecord.fromJson(asMap(data));
  }

  Future<TransactionTagRecord> link({
    required int transactionId,
    required int tagId,
  }) async {
    final data = await _api.post(
      '/transaction-tags',
      data: {'transaction_id': transactionId, 'tag_id': tagId},
    );
    return TransactionTagRecord.fromJson(asMap(data));
  }

  Future<void> unlink(int transactionTagId) async {
    await _api.delete('/transaction-tags/$transactionTagId');
  }
}
