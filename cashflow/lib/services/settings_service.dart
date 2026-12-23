import '../core/network/api_client.dart';
import '../core/utils/json_utils.dart';
import '../models/user_settings.dart';

/// REST calls for `/user-settings`.
class SettingsService {
  SettingsService(this._api);

  final ApiClient _api;

  Future<UserSettings> _getOrCreate() async {
    final data = await _api.get(
      '/user-settings',
      query: {'skip': 0, 'limit': 1},
    );
    final rows = asMapList(data);
    if (rows.isNotEmpty) return UserSettings.fromJson(rows.first);
    final created = await _api.post(
      '/user-settings',
      data: {
        'theme': 'light',
        'language': 'en',
        'currency': 'USD',
        'notifications_enabled': true,
      },
    );
    return UserSettings.fromJson(asMap(created));
  }

  /// Sends local preference changes to the API. Creates the row if missing.
  Future<void> sync({
    String? theme,
    String? currency,
    bool? notificationsEnabled,
  }) async {
    final current = await _getOrCreate();
    final changes = <String, dynamic>{
      if (theme != null) 'theme': theme,
      if (currency != null) 'currency': currency,
      if (notificationsEnabled != null)
        'notifications_enabled': notificationsEnabled,
    };
    if (changes.isEmpty) return;
    await _api.patch('/user-settings/${current.settingsId}', data: changes);
  }
}
