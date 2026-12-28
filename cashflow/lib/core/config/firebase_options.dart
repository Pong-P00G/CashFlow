import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase options for the cashflow project.
///
/// The defaults come from `google-services.json` (project `cashflow-cf-46be3`)
/// so Android, iOS, Web and desktop can all start Firebase. Every value can be
/// overridden with a `--dart-define` value.
class DefaultFirebaseOptions {
  DefaultFirebaseOptions._();

  // These are public Firebase client settings (the same values live in
  // google-services.json). They are not secrets. Every value still can be
  // overridden with a --dart-define value.
  static const _apiKey = String.fromEnvironment(
    'FIREBASE_API_KEY',
    defaultValue: 'AIzaSyC4F2h2tRjDi_ZDuRUVk38n8EzFSR63IV0',
  );
  static const _appId = String.fromEnvironment(
    'FIREBASE_APP_ID',
    defaultValue: '1:31608626255:android:cb25eff5d0d78ca1cf9e3a',
  );
  static const _messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
    defaultValue: '31608626255',
  );
  static const _projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
    defaultValue: 'cashflow-cf-46be3',
  );
  static const _authDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
    defaultValue: 'cashflow-cf-46be3.firebaseapp.com',
  );
  static const _storageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
    defaultValue: 'cashflow-cf-46be3.firebasestorage.app',
  );
  static const _measurementId =
      String.fromEnvironment('FIREBASE_MEASUREMENT_ID');
  static const _iosClientId = String.fromEnvironment('FIREBASE_IOS_CLIENT_ID');
  static const _androidClientId = String.fromEnvironment(
    'FIREBASE_ANDROID_CLIENT_ID',
    defaultValue:
        '31608626255-1ch2iajme2jo6rnhbcikefosr1t8psd2.apps.googleusercontent.com',
  );

  static bool get isConfigured =>
      _apiKey.isNotEmpty &&
      _appId.isNotEmpty &&
      _messagingSenderId.isNotEmpty &&
      _projectId.isNotEmpty;

  static bool get _isApple =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  static FirebaseOptions get currentPlatform {
    return FirebaseOptions(
      apiKey: _apiKey,
      appId: _appId,
      messagingSenderId: _messagingSenderId,
      projectId: _projectId,
      authDomain: _authDomain.isEmpty ? null : _authDomain,
      storageBucket: _storageBucket.isEmpty ? null : _storageBucket,
      measurementId: _measurementId.isEmpty ? null : _measurementId,
      iosClientId: _isApple && _iosClientId.isNotEmpty ? _iosClientId : null,
      androidClientId: !_isApple && _androidClientId.isNotEmpty
          ? _androidClientId
          : null,
    );
  }
}
