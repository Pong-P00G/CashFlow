import 'package:equatable/equatable.dart';

import '../core/utils/json_utils.dart';

/// Server-side user settings row.
class UserSettings extends Equatable {
  const UserSettings({
    required this.settingsId,
    this.theme = 'light',
    this.language = 'en',
    this.currency = 'USD',
    this.notificationsEnabled = true,
  });

  final int settingsId;
  final String theme;
  final String language;
  final String currency;
  final bool notificationsEnabled;

  factory UserSettings.fromJson(Map<String, dynamic> json) {
    return UserSettings(
      settingsId: asInt(json['settings_id']),
      theme: asString(json['theme'], fallback: 'light'),
      language: asString(json['language'], fallback: 'en'),
      currency: asString(json['currency'], fallback: 'USD'),
      notificationsEnabled: asBool(json['notifications_enabled'], fallback: true),
    );
  }

  @override
  List<Object?> get props => [
    settingsId,
    theme,
    language,
    currency,
    notificationsEnabled,
  ];
}
