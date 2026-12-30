import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/workspace.dart';
import '../services/device_service.dart';
import 'auth_providers.dart';
import 'core_providers.dart';

final deviceServiceProvider = Provider<DeviceService>((ref) {
  return DeviceService(ref.watch(apiClientProvider));
});

/// Signed-in devices for the current user with toggle and remove actions.
final devicesControllerProvider =
    AsyncNotifierProvider<DevicesController, List<DeviceRecord>>(
      DevicesController.new,
    );

class DevicesController extends AsyncNotifier<List<DeviceRecord>> {
  DeviceService get _service => ref.read(deviceServiceProvider);

  @override
  Future<List<DeviceRecord>> build() async {
    if (ref.watch(currentFirebaseUserProvider) == null) return const [];
    return _service.list();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_service.list);
  }

  Future<void> setActive(DeviceRecord device, bool isActive) async {
    final updated = await _service.updateDevice(
      device.deviceId,
      isActive: isActive,
    );
    _replace(updated);
  }

  Future<void> delete(DeviceRecord device) async {
    await _service.deleteDevice(device.deviceId);
    final current = state.value ?? const <DeviceRecord>[];
    state = AsyncData(
      current.where((item) => item.deviceId != device.deviceId).toList(),
    );
  }

  void _replace(DeviceRecord updated) {
    final current = state.value ?? const <DeviceRecord>[];
    state = AsyncData([
      for (final item in current)
        if (item.deviceId == updated.deviceId) updated else item,
    ]);
  }
}
