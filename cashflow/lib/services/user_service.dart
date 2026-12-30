import '../core/network/api_client.dart';
import '../core/utils/json_utils.dart';
import '../models/app_user.dart';
import '../models/workspace.dart';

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

  /// Reads the avatar row of [userId], or null when the user has no avatar.
  Future<UserAvatarRecord?> getAvatar(int userId) async {
    final data = await _api.get(
      '/user-avatars',
      query: const {'skip': 0, 'limit': 500},
    );
    for (final row in asMapList(data).map(UserAvatarRecord.fromJson)) {
      if (row.userId == userId) return row;
    }
    return null;
  }

  /// Creates or replaces the avatar URL of [userId].
  Future<UserAvatarRecord> saveAvatar(int userId, String url) async {
    final existing = await getAvatar(userId);
    if (existing != null) {
      final data = await _api.patch(
        '/user-avatars/${existing.avatarId}',
        data: {'url': url},
      );
      return UserAvatarRecord.fromJson(asMap(data));
    }
    final data = await _api.post('/user-avatars', data: {'url': url});
    return UserAvatarRecord.fromJson(asMap(data));
  }

  /// Removes the avatar row of [userId], if one exists.
  Future<void> deleteAvatar(int userId) async {
    final existing = await getAvatar(userId);
    if (existing == null) return;
    await _api.delete('/user-avatars/${existing.avatarId}');
  }
}
