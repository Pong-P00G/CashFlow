import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/network/auth_interceptor.dart';
import '../services/account_service.dart';
import '../services/auth_service.dart';
import '../services/budget_service.dart';
import '../services/category_service.dart';
import '../services/goal_service.dart';
import '../services/settings_service.dart';
import '../services/tag_service.dart';
import '../services/transaction_service.dart';
import '../services/user_service.dart';
import '../services/workspace_service.dart';

/// Overridden in `main()` with the loaded [SharedPreferences] instance.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

/// Overridden in `main()` after Firebase starts. False means Firebase is not
/// configured, so auth screens show a setup message instead of crashing.
final firebaseInitializedProvider = Provider<bool>((ref) => false);

final firebaseAuthOrNullProvider = Provider<FirebaseAuth?>((ref) {
  if (!ref.watch(firebaseInitializedProvider)) return null;
  try {
    return FirebaseAuth.instance;
  } catch (_) {
    return null;
  }
});

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(firebaseAuthOrNullProvider));
});

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );
  dio.interceptors.add(
    AuthInterceptor(
      dio: dio,
      authProvider: () => ref.read(firebaseAuthOrNullProvider),
      onAuthFailure: () async {
        // The interceptor already signs out of Firebase. This callback is a
        // hook for extra cleanup; the router sends the user to login when the
        // auth stream emits null.
      },
    ),
  );
  ref.onDispose(dio.close);
  return dio;
});

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(ref.watch(dioProvider));
});

final userServiceProvider = Provider<UserService>((ref) {
  return UserService(ref.watch(apiClientProvider));
});

final accountServiceProvider = Provider<AccountService>((ref) {
  return AccountService(ref.watch(apiClientProvider));
});

final categoryServiceProvider = Provider<CategoryService>((ref) {
  return CategoryService(ref.watch(apiClientProvider));
});

final transactionServiceProvider = Provider<TransactionService>((ref) {
  return TransactionService(ref.watch(apiClientProvider));
});

final budgetServiceProvider = Provider<BudgetService>((ref) {
  return BudgetService(ref.watch(apiClientProvider));
});

final goalServiceProvider = Provider<GoalService>((ref) {
  return GoalService(ref.watch(apiClientProvider));
});

final settingsServiceProvider = Provider<SettingsService>((ref) {
  return SettingsService(ref.watch(apiClientProvider));
});

final workspaceServiceProvider = Provider<WorkspaceService>((ref) {
  return WorkspaceService(ref.watch(apiClientProvider));
});

final tagServiceProvider = Provider<TagService>((ref) {
  return TagService(ref.watch(apiClientProvider));
});
