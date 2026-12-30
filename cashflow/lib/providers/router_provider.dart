import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/accounts/account_details_route.dart';
import '../features/accounts/accounts_screen.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/budgets/budgets_screen.dart';
import '../features/budgets/create_budget_screen.dart';
import '../features/categories/categories_screen.dart';
import '../features/goals/create_goal_screen.dart';
import '../features/home/home_screen.dart';
import '../features/merchants/merchants_screen.dart';
import '../features/net_worth/net_worth_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/payments/payment_history_screen.dart';
import '../features/plan/upcoming_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/settings/currency_screen.dart';
import '../features/settings/delete_account_screen.dart';
import '../features/settings/devices_screen.dart';
import '../features/settings/language_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/notifications_screen.dart';
import '../features/settings/theme_currency_screen.dart';
import '../features/shell/main_shell.dart';
import '../features/splash/splash_screen.dart';
import '../features/transactions/transaction_details_route.dart';
import '../features/transactions/transaction_form_screen.dart';
import '../features/transactions/transactions_screen.dart';
import '../models/enums.dart';
import '../providers/auth_providers.dart';
import '../providers/settings_providers.dart';
import '../core/motion/app_motion.dart';

/// Shared slide-up + fade page transition for routes pushed above the shell.
Page<dynamic> _buildTransitionPage(
  BuildContext context,
  GoRouterState state,
  Widget child,
) {
  return CustomTransitionPage(
    key: state.pageKey,
    child: child,
    transitionDuration: AppMotion.of(context, AppMotion.slow),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.12),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
        child: FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      );
    },
  );
}

/// Tells GoRouter to rerun [GoRouter.redirect] when auth or settings change.
class _RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// App router configuration.
final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen(authStateChangesProvider, (_, _) => refreshNotifier.notify());
  ref.listen(settingsControllerProvider, (_, _) => refreshNotifier.notify());
  ref.listen(onboardingSeenProvider, (_, _) => refreshNotifier.notify());
  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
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
        if (isLoggedIn) return '/home';
        if (onboardingSeen) return '/login';
        return null;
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

      // Bottom navigation shell. Branches: 0 Home, 1 Activity,
      // 2 Budgets (reachable via Settings), 3 Insights, 4 Net worth.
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
                path: '/transactions',
                builder: (context, state) => const TransactionsScreen(),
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
                path: '/reports',
                builder: (context, state) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/net-worth',
                builder: (context, state) => const NetWorthScreen(),
              ),
            ],
          ),
        ],
      ),

      // Detail and form routes (pushed above the shell)
      GoRoute(
        path: '/upcoming',
        pageBuilder: (context, state) =>
            _buildTransitionPage(context, state, const UpcomingScreen()),
      ),
      GoRoute(
        path: '/payments',
        pageBuilder: (context, state) =>
            _buildTransitionPage(context, state, const PaymentHistoryScreen()),
      ),
      GoRoute(
        path: '/merchants',
        pageBuilder: (context, state) =>
            _buildTransitionPage(context, state, const MerchantsScreen()),
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (context, state) =>
            _buildTransitionPage(context, state, const SettingsScreen()),
      ),
      GoRoute(
        path: '/notifications',
        pageBuilder: (context, state) =>
            _buildTransitionPage(context, state, const NotificationsScreen()),
      ),
      GoRoute(
        path: '/settings/devices',
        pageBuilder: (context, state) =>
            _buildTransitionPage(context, state, const DevicesScreen()),
      ),
      GoRoute(
        path: '/accounts',
        pageBuilder: (context, state) =>
            _buildTransitionPage(context, state, const AccountsScreen()),
      ),
      GoRoute(
        path: '/accounts/:id',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return _buildTransitionPage(
              context,
              state,
              Scaffold(
                appBar: AppBar(title: const Text('Account details')),
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Invalid account id'),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => context.go('/accounts'),
                        child: const Text('Back to accounts'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          return _buildTransitionPage(
            context,
            state,
            AccountDetailsRoute(accountId: id),
          );
        },
      ),
      GoRoute(
        path: '/categories',
        pageBuilder: (context, state) =>
            _buildTransitionPage(context, state, const CategoriesScreen()),
      ),
      GoRoute(
        path: '/profile',
        pageBuilder: (context, state) =>
            _buildTransitionPage(context, state, const ProfileScreen()),
      ),
      GoRoute(
        path: '/settings/theme',
        pageBuilder: (context, state) =>
            _buildTransitionPage(context, state, const ThemeCurrencyScreen()),
      ),
      GoRoute(
        path: '/settings/currency',
        pageBuilder: (context, state) =>
            _buildTransitionPage(context, state, const CurrencyScreen()),
      ),
      GoRoute(
        path: '/settings/language',
        builder: (context, state) => const LanguageScreen(),
      ),
      GoRoute(
        path: '/settings/delete',
        pageBuilder: (context, state) =>
            _buildTransitionPage(context, state, const DeleteAccountScreen()),
      ),
      GoRoute(
        path: '/transactions/add',
        builder: (context, state) {
          final query = state.uri.queryParameters;
          TransactionType? type;
          final typeValue = query['type'];
          if (typeValue != null) {
            for (final item in TransactionType.values) {
              if (item.value == typeValue) type = item;
            }
          }
          final dateValue = query['date'];
          return TransactionFormScreen(
            transactionId: null,
            initialType: type,
            initialAccountId: int.tryParse(query['account_id'] ?? ''),
            initialCategoryId: int.tryParse(query['category_id'] ?? ''),
            initialDate: dateValue == null
                ? null
                : DateTime.tryParse(dateValue),
          );
        },
      ),
      GoRoute(
        path: '/transactions/:id',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return _buildTransitionPage(
              context,
              state,
              Scaffold(
                appBar: AppBar(title: const Text('Transaction details')),
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Invalid transaction id'),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => context.go('/transactions'),
                        child: const Text('Back to transactions'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          return _buildTransitionPage(
            context,
            state,
            TransactionDetailsRoute(id: id),
          );
        },
      ),
      GoRoute(
        path: '/transactions/:id/edit',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return _buildTransitionPage(
              context,
              state,
              Scaffold(
                appBar: AppBar(title: const Text('Edit transaction')),
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Invalid transaction id'),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => context.go('/transactions'),
                        child: const Text('Back to transactions'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          return _buildTransitionPage(
            context,
            state,
            TransactionFormScreen(transactionId: id),
          );
        },
      ),
      GoRoute(
        path: '/budgets/create',
        pageBuilder: (context, state) =>
            _buildTransitionPage(context, state, const CreateBudgetScreen()),
      ),
      GoRoute(
        path: '/goals/create',
        pageBuilder: (context, state) =>
            _buildTransitionPage(context, state, const CreateGoalScreen()),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Page not found: ${state.uri}'),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => context.go('/home'),
              child: const Text('Go to home'),
            ),
          ],
        ),
      ),
    ),
  );
  ref.onDispose(() {
    refreshNotifier.dispose();
    router.dispose();
  });
  return router;
});
