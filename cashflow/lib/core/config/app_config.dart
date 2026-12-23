import 'package:flutter/foundation.dart';

/// App-wide configuration and preference keys.
///
/// Override values at build time with `--dart-define`:
/// `API_BASE_URL`, `FIREBASE_*`, `GOOGLE_CLIENT_ID`, `GOOGLE_SERVER_CLIENT_ID`.
class AppConfig {
  AppConfig._();

  static const appName = 'CashFlow';

  static const _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// API root that already includes the `/api/v1` prefix.
  static String get apiBaseUrl {
    var raw = _apiBaseUrl;
    if (raw.isEmpty) {
      if (kIsWeb) {
        raw = 'http://localhost:8000';
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        raw = 'http://10.0.2.2:8000';
      } else {
        raw = 'http://localhost:8000';
      }
    }
    while (raw.endsWith('/')) {
      raw = raw.substring(0, raw.length - 1);
    }
    return raw.endsWith('/api/v1') ? raw : '$raw/api/v1';
  }

  static const googleClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');
  static const googleServerClientId =
      String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

  static const onboardingSeenKey = 'onboarding_seen';
  static const themeKey = 'theme_mode';
  static const currencyKey = 'currency_code';
  static const notificationsKey = 'notifications_enabled';
}
