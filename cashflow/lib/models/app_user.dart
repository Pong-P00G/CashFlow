import 'package:equatable/equatable.dart';

import '../core/utils/json_utils.dart';

/// Local user row returned by the API.
class AppUser extends Equatable {
  const AppUser({
    required this.userId,
    this.firebaseUid,
    this.username,
    this.email,
    this.role = 'user',
    this.status = 'active',
    this.phoneNumber,
    this.isActive = true,
    this.isVerified = false,
    this.createdAt,
    this.lastLogin,
  });

  final int userId;
  final String? firebaseUid;
  final String? username;
  final String? email;
  final String role;
  final String status;
  final String? phoneNumber;
  final bool isActive;
  final bool isVerified;
  final DateTime? createdAt;
  final DateTime? lastLogin;

  String get displayName {
    final name = username?.trim();
    if (name != null && name.isNotEmpty) return name;
    final mail = email?.trim();
    if (mail != null && mail.isNotEmpty) {
      return mail.split('@').first;
    }
    return 'CashFlow user';
  }

  bool get isAdmin => role == 'admin';

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      userId: asInt(json['user_id']),
      firebaseUid: asStringOrNull(json['firebase_uid']),
      username: asStringOrNull(json['username']),
      email: asStringOrNull(json['email']),
      role: asString(json['role'], fallback: 'user'),
      status: asString(json['status'], fallback: 'active'),
      phoneNumber: asStringOrNull(json['phone_number']),
      isActive: asBool(json['is_active'], fallback: true),
      isVerified: asBool(json['is_verified']),
      createdAt: asDateTimeOrNull(json['created_at']),
      lastLogin: asDateTimeOrNull(json['last_login']),
    );
  }

  @override
  List<Object?> get props => [
    userId,
    firebaseUid,
    username,
    email,
    role,
    status,
    phoneNumber,
    isActive,
    isVerified,
    createdAt,
    lastLogin,
  ];
}
