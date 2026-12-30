import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_user.dart';
import '../models/workspace.dart';
import '../services/auth_service.dart';
import 'core_providers.dart';

/// Emits the signed-in Firebase user, or null after sign-out.
final authStateChangesProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges();
});

final currentFirebaseUserProvider = Provider<User?>((ref) {
  return ref.watch(authStateChangesProvider).value;
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(currentFirebaseUserProvider) != null;
});

/// Drives sign-in, sign-up, password reset, sign-out and account deletion.
///
/// Each action returns an error message for the UI, or null on success.
final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);

class AuthController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  AuthService get _service => ref.read(authServiceProvider);

  Future<String?> signInWithEmail(String email, String password) {
    return _run(() => _service.signInWithEmail(email, password));
  }

  Future<String?> register({
    required String email,
    required String password,
    String? username,
  }) {
    return _run(
      () => _service.register(
        email: email,
        password: password,
        username: username,
      ),
    );
  }

  Future<String?> sendPasswordResetEmail(String email) {
    return _run(() => _service.sendPasswordResetEmail(email));
  }

  Future<String?> signInWithGoogle() {
    return _run(_service.signInWithGoogle);
  }

  Future<String?> signInWithFacebook() {
    return _run(_service.signInWithFacebook);
  }

  Future<String?> signOut() {
    return _run(_service.signOut);
  }

  Future<String?> deleteAccount() {
    return _run(_service.deleteAccount);
  }

  Future<String?> _run(Future<void> Function() action) async {
    state = const AsyncLoading();
    try {
      await action();
      state = const AsyncData(null);
      return null;
    } on AuthException catch (error) {
      state = const AsyncData(null);
      return error.cancelled ? null : error.message;
    } catch (_) {
      state = const AsyncData(null);
      return 'Something went wrong. Try again.';
    }
  }
}

/// Local user row for the signed-in Firebase account.
final profileProvider = FutureProvider<AppUser?>((ref) async {
  final user = ref.watch(currentFirebaseUserProvider);
  if (user == null) return null;
  return ref.watch(userServiceProvider).getCurrentUser();
});

/// Avatar row for the signed-in user, or null when none is set.
final avatarProvider = FutureProvider<UserAvatarRecord?>((ref) async {
  final user = ref.watch(currentFirebaseUserProvider);
  if (user == null) return null;
  final profile = await ref.watch(profileProvider.future);
  if (profile == null) return null;
  return ref.watch(userServiceProvider).getAvatar(profile.userId);
});
