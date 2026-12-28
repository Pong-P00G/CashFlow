import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/accounts/accounts_screen.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/budgets/budgets_screen.dart';
import '../features/budgets/create_budget_screen.dart';
import '../features/categories/categories_screen.dart';
import '../features/goals/create_goal_screen.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/settings/delete_account_screen.dart';
import '../features/settings/language_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/theme_currency_screen.dart';
import '../features/shell/main_shell.dart';
import '../features/splash/splash_screen.dart';
import '../features/transactions/transaction_details_route.dart';
import '../features/transactions/transaction_form_screen.dart';
import '../features/transactions/transactions_screen.dart';
import '../models/enums.dart';
import '../providers/auth_providers.dart';
import '../providers/settings_providers.dart';

/// App router configuration.
final routerProvider = Provider<GoRouter>((ref) {
  // GoRouter needs a Listenable to run redirects again when auth or onboarding
  // state changes.
  final refresh = ValueNotifier<int>(0);
  ref.listen(authStateChangesProvider, (_, _) => refresh.value++);
  ref.listen(onboardingSeenProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final authState = ref.read(authStateChangesProvider);
      final isLoggedIn = authState.value != null;
      final onboardingSeen = ref.read(onboardingSeenProvider);

      // Splash: wait for the auth stream before choosing a destination.
      if (location == '/splash') {
        if (authState.isLoading) return null;
        if (!onboardingSeen) return '/onboarding';
        return isLoggedIn ? '/home' : '/login';
      }

      // Onboarding: only for signed-out users on first run.
      if (location == '/onboarding') {
        return isLoggedIn ? '/home' : null;
      }

      final isAuthScreen =
          location == '/login' ||
          location == '/register' ||
          location == '/forgot-password';
      if (isAuthScreen) {
        return isLoggedIn ? '/home' : null;
      }

      // Off auth screens: redirect to login if not logged in.
      if (!isLoggedIn) {
        return '/login';
      }
      return null;
    },
    routes: [
      // Splash screen (shown briefly at startup)
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),

      // Onboarding (first-run)
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),

      // Auth routes
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),

      // Bottom navigation shell (Home, Reports, Budgets, Transactions, Settings)
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reports',
                builder: (context, state) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/budgets',
                builder: (context, state) => const BudgetsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transactions',
                builder: (context, state) => const TransactionsScreen(),
              ),
            ],
          ),
        ],
      ),

      // Detail and form routes (pushed above the shell)
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/accounts',
        builder: (context, state) => const AccountsScreen(),
      ),
      GoRoute(
        path: '/categories',
        builder: (context, state) => const CategoriesScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/settings/theme',
        builder: (context, state) => const ThemeCurrencyScreen(),
      ),
      GoRoute(
        path: '/settings/language',
        builder: (context, state) => const LanguageScreen(),
      ),
      GoRoute(
        path: '/settings/delete',
        builder: (context, state) => const DeleteAccountScreen(),
      ),
      GoRoute(
        path: '/transactions/add',
        builder: (context, state) {
          final typeParam = state.uri.queryParameters['type'];
          return TransactionFormScreen(
            initialType: typeParam == null
                ? null
                : TransactionType.fromValue(typeParam),
          );
        },
      ),
      GoRoute(
        path: '/transactions/:id/edit',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Edit transaction')),
              body: const Center(child: Text('Invalid transaction id')),
            );
          }
          return TransactionFormScreen(transactionId: id);
        },
      ),
      GoRoute(
        path: '/transactions/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Transaction details')),
              body: const Center(child: Text('Invalid transaction id')),
            );
          }
          return TransactionDetailsRoute(id: id);
        },
      ),
      GoRoute(
        path: '/budgets/create',
        builder: (context, state) => const CreateBudgetScreen(),
      ),
      GoRoute(
        path: '/goals/create',
        builder: (context, state) => const CreateGoalScreen(),
      ),
    ],
    errorBuilder: (context, state) =>
        Scaffold(body: Center(child: Text('Page not found: ${state.uri}'))),
  );
  ref.onDispose(router.dispose);
  return router;
});
