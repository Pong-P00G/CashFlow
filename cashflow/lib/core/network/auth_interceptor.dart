import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Adds the current Firebase ID token to every request.
///
/// When the API answers 401, it refreshes the token once and retries the
/// request. If the retry still fails, it calls [onAuthFailure] so the app can
/// sign out and go back to the login screen.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.dio,
    required this.authProvider,
    required this.onAuthFailure,
  });

  final Dio dio;
  final FirebaseAuth? Function() authProvider;
  final Future<void> Function() onAuthFailure;

  static const _retryKey = 'auth_retried';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _token(forceRefresh: false);
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final isUnauthorized = err.response?.statusCode == 401;
    final alreadyRetried = options.extra[_retryKey] == true;

    if (!isUnauthorized || alreadyRetried) {
      handler.next(err);
      return;
    }

    final token = await _token(forceRefresh: true);
    if (token == null || token.isEmpty) {
      await _failAuth();
      handler.next(err);
      return;
    }

    options.extra[_retryKey] = true;
    options.headers['Authorization'] = 'Bearer $token';

    try {
      final response = await dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (retryError) {
      if (retryError.response?.statusCode == 401) {
        await _failAuth();
      }
      handler.next(retryError);
    } catch (_) {
      await _failAuth();
      handler.next(err);
    }
  }

  Future<String?> _token({required bool forceRefresh}) async {
    final user = authProvider()?.currentUser;
    if (user == null) return null;
    try {
      return await user.getIdToken(forceRefresh);
    } catch (_) {
      return null;
    }
  }

  Future<void> _failAuth() async {
    try {
      await authProvider()?.signOut();
    } catch (_) {
      // Signing out locally is best effort; the caller still gets the 401.
    }
    await onAuthFailure();
  }
}
