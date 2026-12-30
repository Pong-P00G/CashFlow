import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase options for the cashflow project (`cashflow-cf-46be3`).
///
/// Android defaults come from `android/app/google-services.json`; Web defaults
/// come from the registered Firebase Web app. Every value can be overridden
/// with a `--dart-define` value. Apple platforms fall back to the native
/// `GoogleService-Info.plist` when no overrides are supplied.
class DefaultFirebaseOptions {
  DefaultFirebaseOptions._();

  static const _apiKey = String.fromEnvironment(
    'FIREBASE_API_KEY',
  );
  static const _appId = String.fromEnvironment(
    'FIREBASE_APP_ID',
  );
  static const _messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
    defaultValue: '31608626255',
  );
  static const _projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
  );
  static const _authDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
  );
  static const _storageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
    defaultValue: 'cashflow-cf-46be3.firebasestorage.app',
  );
  static const _measurementId = String.fromEnvironment(
    'FIREBASE_MEASUREMENT_ID',
  );
  static const _iosClientId = String.fromEnvironment('FIREBASE_IOS_CLIENT_ID');
  static const _androidClientId = String.fromEnvironment(
    'FIREBASE_ANDROID_CLIENT_ID',
    defaultValue:
        '31608626255-1ch2iajme2jo6rnhbcikefosr1t8psd2.apps.googleusercontent.com',
  );

  // Web app: 1:31608626255:web:711b4261baf868d4cf9e3a
  static const _webApiKey = 'AIzaSyA0OKULZ95OtLzmWapLFQrr5FSEo5xeXvs';
  static const _webAppId = '1:31608626255:web:711b4261baf868d4cf9e3a';
  static const _webMeasurementId = 'G-G7LG2ZYELT';

  // Android app from google-services.json.
  static const _androidApiKey = 'AIzaSyC4F2h2tRjDi_ZDuRUVk38n8EzFSR63IV0';
  static const _androidAppId = '1:31608626255:android:cb25eff5d0d78ca1cf9e3a';
  static const _googleServerClientId =
      '31608626255-1ch2iajme2jo6rnhbcikefosr1t8psd2.apps.googleusercontent.com';

  static const _defaultMessagingSenderId = '31608626255';
  static const _defaultProjectId = 'cashflow-cf-46be3';
  static const _defaultAuthDomain = 'cashflow-cf-46be3.firebaseapp.com';
  static const _defaultStorageBucket = 'cashflow-cf-46be3.firebasestorage.app';

  static bool get _isApple =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  static bool get _usesAndroidDefaults =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Web, Windows and Linux share the Web app settings. The Web app is the
  /// only registered app that can start Firebase Auth on desktop.
  static bool get _usesWebDefaults =>
      kIsWeb ||
      (!_isApple && defaultTargetPlatform != TargetPlatform.android);

  static String get _resolvedApiKey {
    if (_apiKey.isNotEmpty) return _apiKey;
    if (_usesAndroidDefaults) return _androidApiKey;
    if (_usesWebDefaults) return _webApiKey;
    return '';
  }

  static String get _resolvedAppId {
    if (_appId.isNotEmpty) return _appId;
    if (_usesAndroidDefaults) return _androidAppId;
    if (_usesWebDefaults) return _webAppId;
    return '';
  }

  static String get _resolvedMessagingSenderId => _messagingSenderId.isEmpty
      ? _defaultMessagingSenderId
      : _messagingSenderId;

  static String get _resolvedProjectId =>
      _projectId.isEmpty ? _defaultProjectId : _projectId;

  static bool get isConfigured =>
      _resolvedApiKey.isNotEmpty &&
      _resolvedAppId.isNotEmpty &&
      _resolvedMessagingSenderId.isNotEmpty &&
      _resolvedProjectId.isNotEmpty;

  static FirebaseOptions get currentPlatform {
    return FirebaseOptions(
      apiKey: _resolvedApiKey,
      appId: _resolvedAppId,
      messagingSenderId: _resolvedMessagingSenderId,
      projectId: _resolvedProjectId,
      authDomain: _authDomain.isEmpty ? _defaultAuthDomain : _authDomain,
      storageBucket: _storageBucket.isEmpty
          ? _defaultStorageBucket
          : _storageBucket,
      measurementId: _measurementId.isEmpty
          ? (kIsWeb ? _webMeasurementId : null)
          : _measurementId,
      iosClientId: _isApple && _iosClientId.isNotEmpty ? _iosClientId : null,
      androidClientId: !kIsWeb && !_isApple
          ? (_androidClientId.isEmpty
                ? (_usesAndroidDefaults ? _googleServerClientId : null)
                : _androidClientId)
          : null,
    );
  }
}
