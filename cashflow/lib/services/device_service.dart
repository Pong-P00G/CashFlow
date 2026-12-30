import '../core/network/api_client.dart';
import '../core/utils/json_utils.dart';
import '../models/workspace.dart';

/// REST calls for `/devices`.
class DeviceService {
  DeviceService(this._api);

  final ApiClient _api;

  static const _listQuery = {'skip': 0, 'limit': 500};

  Future<List<DeviceRecord>> list() async {
    final data = await _api.get('/devices', query: _listQuery);
    return asMapList(data).map(DeviceRecord.fromJson).toList();
  }

  Future<DeviceRecord> updateDevice(
    int deviceId, {
    bool? isActive,
    String? deviceName,
  }) async {
    final data = await _api.patch(
      '/devices/$deviceId',
      data: {
        'is_active': ?isActive,
        'device_name': ?deviceName,
      },
    );
    return DeviceRecord.fromJson(asMap(data));
  }

  Future<void> deleteDevice(int deviceId) async {
    await _api.delete('/devices/$deviceId');
  }
}
