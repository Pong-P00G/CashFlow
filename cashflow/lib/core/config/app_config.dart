import 'package:flutter/foundation.dart';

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

  /// Web OAuth client ID from `google-services.json`. Android uses it as the
  /// server client ID for Google Sign-In; override with `--dart-define`.
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '31608626255-1ch2iajme2jo6rnhbcikefosr1t8psd2.apps.googleusercontent.com',
  );

  /// Facebook app ID for the desktop Facebook login dialog. Set it with
  /// `--dart-define=FACEBOOK_APP_ID=...`.
  static const facebookAppId = String.fromEnvironment('FACEBOOK_APP_ID');

  static const onboardingSeenKey = 'onboarding_seen';
  static const themeKey = 'theme_mode';
  static const currencyKey = 'currency_code';
  static const languageKey = 'language_code';
  static const notificationsKey = 'notifications_enabled';
  static const reduceMotionKey = 'reduce_motion';
  static const investmentsKey = 'investments';
}
