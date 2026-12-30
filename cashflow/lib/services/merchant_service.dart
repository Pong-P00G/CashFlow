import '../core/network/api_client.dart';
import '../core/utils/json_utils.dart';
import '../models/workspace.dart';

/// REST calls for `/merchants`.
class MerchantService {
  MerchantService(this._api);

  final ApiClient _api;

  static const _listQuery = {'skip': 0, 'limit': 500};

  Future<List<MerchantRecord>> list() async {
    final data = await _api.get('/merchants', query: _listQuery);
    return asMapList(data).map(MerchantRecord.fromJson).toList();
  }

  Future<MerchantRecord> create({
    required String name,
    String? website,
    String? phone,
    String? email,
    String? notes,
    bool isActive = true,
  }) async {
    final data = await _api.post(
      '/merchants',
      data: {
        'name': name.trim(),
        'website': _clean(website),
        'phone': _clean(phone),
        'email': _clean(email),
        'notes': _clean(notes),
        'is_active': isActive,
      },
    );
    return MerchantRecord.fromJson(asMap(data));
  }

  Future<MerchantRecord> update(
    int merchantId,
    Map<String, dynamic> fields,
  ) async {
    final data = await _api.patch('/merchants/$merchantId', data: fields);
    return MerchantRecord.fromJson(asMap(data));
  }

  Future<void> delete(int merchantId) async {
    await _api.delete('/merchants/$merchantId');
  }

  static String? _clean(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }
}
