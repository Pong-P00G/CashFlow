import '../core/network/api_client.dart';
import '../core/utils/json_utils.dart';
import '../models/app_user.dart';

/// REST calls for the authenticated user's profile.
class UserService {
  UserService(this._api);

  final ApiClient _api;

  /// Reads the signed-in user's own row, regardless of role.
  Future<AppUser> getCurrentUser() async {
    final data = await _api.get('/users/me');
    return AppUser.fromJson(asMap(data));
  }

  Future<AppUser> updateProfile(
    int userId, {
    String? username,
    String? phoneNumber,
  }) async {
    final payload = <String, dynamic>{};
    if (username != null) {
      final cleaned = username.trim();
      payload['username'] = cleaned.isEmpty ? null : cleaned;
    }
    if (phoneNumber != null) {
      final cleaned = phoneNumber.trim();
      payload['phone_number'] = cleaned.isEmpty ? null : cleaned;
    }
    final data = await _api.patch('/users/$userId', data: payload);
    return AppUser.fromJson(asMap(data));
  }
}
