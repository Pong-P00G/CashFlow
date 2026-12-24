import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/config/app_config.dart';

/// Error with a user-facing message from the Firebase Auth layer.
class AuthException implements Exception {
  const AuthException(this.message, {this.cancelled = false});

  final String message;
  final bool cancelled;

  @override
  String toString() => message;
}

/// Firebase Authentication service.
///
/// [FirebaseAuth] is nullable so the app can still open when Firebase has no
/// configuration. Every method then returns a clear error instead of crashing.
class AuthService {
  AuthService(this._auth);

  final FirebaseAuth? _auth;
  bool _googleInitialized = false;

  bool get isConfigured => _auth != null;

  Stream<User?> authStateChanges() {
    final auth = _auth;
    if (auth == null) return Stream<User?>.value(null);
    return auth.authStateChanges();
  }

  User? get currentUser => _auth?.currentUser;
  String? get currentUid => _auth?.currentUser?.uid;

  FirebaseAuth _requireAuth() {
    final auth = _auth;
    if (auth == null) {
      throw const AuthException(
        'Firebase is not configured. Add your Firebase settings and restart the app.',
      );
    }
    return auth;
  }

  Future<void> signInWithEmail(String email, String password) async {
    final auth = _requireAuth();
    try {
      await auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapError(error));
    }
  }

  Future<void> register({
    required String email,
    required String password,
    String? username,
  }) async {
    final auth = _requireAuth();
    try {
      final credential = await auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final name = username?.trim();
      if (name != null && name.isNotEmpty) {
        try {
          await credential.user?.updateDisplayName(name);
        } catch (_) {
          // The display name is optional; the account is still usable.
        }
      }
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapError(error));
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final auth = _requireAuth();
    try {
      await auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapError(error));
    }
  }

  Future<void> signInWithGoogle() async {
    final auth = _requireAuth();
    // google_sign_in does not support authenticate() on the web. Use the
    // Firebase Auth popup there instead.
    if (kIsWeb) {
      try {
        await auth.signInWithPopup(GoogleAuthProvider());
      } on FirebaseAuthException catch (error) {
        throw AuthException(_mapError(error));
      }
      return;
    }
    try {
      final google = GoogleSignIn.instance;
      if (!_googleInitialized) {
        await google.initialize(
          clientId: AppConfig.googleClientId.isEmpty
              ? null
              : AppConfig.googleClientId,
          serverClientId: AppConfig.googleServerClientId.isEmpty
              ? null
              : AppConfig.googleServerClientId,
        );
        _googleInitialized = true;
      }
      if (!google.supportsAuthenticate()) {
        throw const AuthException(
          'Google sign-in is not supported on this platform.',
        );
      }
      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthException(
          'Google sign-in did not return an ID token. Check your Google setup.',
        );
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await auth.signInWithCredential(credential);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthException('Sign in cancelled.', cancelled: true);
      }
      throw AuthException(
        'Google sign-in failed. Check your Google setup and try again.',
      );
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapError(error));
    }
  }

  Future<void> signInWithFacebook() async {
    final auth = _requireAuth();
    // The Facebook web SDK needs a Facebook app ID that this project does
    // not set, so use the Firebase Auth popup on the web. It reads the
    // Facebook app settings from the Firebase console.
    if (kIsWeb) {
      try {
        await auth.signInWithPopup(FacebookAuthProvider());
      } on FirebaseAuthException catch (error) {
        throw AuthException(_mapError(error));
      }
      return;
    }
    try {
      final result = await FacebookAuth.instance.login();
      if (result.status == LoginStatus.cancelled) {
        throw const AuthException('Sign in cancelled.', cancelled: true);
      }
      final token = result.accessToken;
      if (result.status != LoginStatus.success || token == null) {
        throw AuthException(
          result.message ?? 'Facebook sign-in failed. Try again.',
        );
      }
      final credential = FacebookAuthProvider.credential(token.tokenString);
      await auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapError(error));
    }
  }

  Future<void> signOut() async {
    try {
      await _auth?.signOut();
    } catch (_) {
      // Local sign-out must still continue.
    }
    try {
      if (_googleInitialized) await GoogleSignIn.instance.signOut();
    } catch (_) {}
    try {
      await FacebookAuth.instance.logOut();
    } catch (_) {}
  }

  Future<void> deleteAccount() async {
    final auth = _requireAuth();
    final user = auth.currentUser;
    if (user == null) {
      throw const AuthException('You are not signed in.');
    }
    try {
      await user.delete();
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapError(error));
    }
  }

  static String _mapError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-disabled':
        return 'This account is disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect.';
      case 'email-already-in-use':
        return 'That email is already registered.';
      case 'weak-password':
        return 'The password is too weak. Use at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled in Firebase.';
      case 'requires-recent-login':
        return 'Sign in again before deleting the account.';
      case 'account-exists-with-different-credential':
        return 'This email already uses a different sign-in method.';
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
      case 'web-context-canceled':
        return 'Sign in cancelled.';
      case 'popup-blocked':
        return 'The sign-in popup was blocked. Allow popups and try again.';
      case 'invalid-api-key':
      case 'app-not-authorized':
        return 'Firebase Auth settings are not valid. Check the Firebase console.';
      case 'unauthorized-domain':
        return 'This domain is not allowed in Firebase Auth.';
      case 'missing-or-invalid-nonce':
        return 'Sign-in failed. Try another method.';
      default:
        return error.message?.trim().isNotEmpty == true
            ? error.message!
            : 'Sign-in failed. Try again.';
    }
  }
}
