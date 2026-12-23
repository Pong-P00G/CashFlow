import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/settings/delete_account_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/theme_currency_screen.dart';
import '../features/splash/splash_screen.dart';
import '../features/accounts/accounts_screen.dart';
import '../features/categories/categories_screen.dart';
import '../features/transactions/transaction_form_screen.dart';
import '../features/transactions/transactions_screen.dart';
import '../features/transactions/transaction_details_screen.dart';
import '../features/budgets/budgets_screen.dart';
import '../features/budgets/create_budget_screen.dart';
import '../features/goals/goals_screen.dart';
import '../features/goals/goal_form_dialog.dart';
import '../features/reports/reports_screen.dart';
import '../models/transaction.dart';
import '../models/enums.dart';
import '../providers/auth_providers.dart';
import '../providers/settings_providers.dart';

/// App router configuration.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final isAuthScreen = state.matchedLocation.startsWith('/login') ||
          state.matchedLocation.startsWith('/register') ||
          state.matchedLocation.startsWith('/forgot-password') ||
          state.matchedLocation.startsWith('/onboarding') ||
          state.matchedLocation.startsWith('/splash');

      final isLoggedIn = ref.watch(isAuthenticatedProvider);

      // On auth screens: allow if not logged in, redirect to home if logged in
      if (isAuthScreen) {
        if (isLoggedIn && !state.matchedLocation.startsWith('/onboarding')) {
          return '/home';
        }
        return null; // allow navigation
      }

      // Off auth screens: redirect to login if not logged in
      if (!isLoggedIn) {
        return '/login';
      }
      return null; // allow navigation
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
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),

      // Home/dashboard
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),

      // Profile
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),

      // Settings
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/settings/theme',
        builder: (context, state) => const ThemeCurrencyScreen(),
      ),
      GoRoute(
        path: '/settings/delete',
        builder: (context, state) => const DeleteAccountScreen(),
      ),

      // Accounts
      GoRoute(
        path: '/accounts',
        builder: (context, state) => const AccountsScreen(),
      ),

      // Categories
      GoRoute(
        path: '/categories',
        builder: (context, state) => const CategoriesScreen(),
      ),

      // Transactions
      GoRoute(
        path: '/transactions',
        builder: (context, state) => const TransactionsScreen(),
      ),
      GoRoute(
        path: '/transactions/add',
        builder: (context, state) => const TransactionFormScreen(transactionId: null),
      ),
      GoRoute(
        path: '/transactions/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id']!);
          if (id == null) {
            return const Scaffold(
              body: Center(child: Text('Invalid transaction id')),
            );
          }
          return TransactionDetailsScreen(
            transaction: TransactionModel(
              id: id,
              userId: 0,
              accountId: 0,
              categoryId: 0,
              type: TransactionType.expense,
              amount: 0,
              currencyCode: 'USD',
              paymentMethod: PaymentMethod.cash,
              transactionDate: DateTime.now(),
            ),
          );
        },
      ),

      // Budgets
      GoRoute(
        path: '/budgets',
        builder: (context, state) => const BudgetsScreen(),
      ),
      GoRoute(
        path: '/budgets/create',
        builder: (context, state) => const CreateBudgetScreen(),
      ),

      // Goals
      GoRoute(
        path: '/goals',
        builder: (context, state) => const GoalsScreen(),
      ),
      GoRoute(
        path: '/goals/create',
        builder: (context, state) => const GoalFormDialog(),
      ),

      // Reports
      GoRoute(
        path: '/reports',
        builder: (context, state) => const ReportsScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Page not found: ${state.uri}'),
      ),
    ),
  );
});