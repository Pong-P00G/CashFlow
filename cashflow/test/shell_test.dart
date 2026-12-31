import 'package:cashflow/core/theme/app_colors.dart';
import 'package:cashflow/core/theme/app_theme.dart';
import 'package:cashflow/features/shell/app_drawer.dart';
import 'package:cashflow/features/shell/bottom_nav_bar.dart';
import 'package:cashflow/features/shell/main_shell.dart';
import 'package:cashflow/models/app_user.dart';
import 'package:cashflow/providers/auth_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const _user = AppUser(
  userId: 1,
  username: 'Sajib Orpio',
  email: 'sajib@example.com',
);

Future<void> _loadFonts() async {
  final loader = FontLoader('Inter');
  for (final path in [
    'assets/fonts/Inter-Regular.ttf',
    'assets/fonts/Inter-Medium.ttf',
    'assets/fonts/Inter-SemiBold.ttf',
    'assets/fonts/Inter-Bold.ttf',
  ]) {
    loader.addFont(rootBundle.load(path));
  }
  await loader.load();
}

Widget _host({required Widget home, required bool dark}) {
  return ProviderScope(
    overrides: [profileProvider.overrideWith((ref) async => _user)],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark ? AppTheme.dark : AppTheme.light,
      home: home,
    ),
  );
}

void _setSurface(WidgetTester tester, double width, double height) {
  tester.view.physicalSize = Size(width * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

Color? _boxColor(WidgetTester tester, Finder finder) {
  final container = tester.widget<AnimatedContainer>(finder);
  return (container.decoration as BoxDecoration?)?.color;
}

Color? _appsFill(WidgetTester tester) {
  return _boxColor(
    tester,
    find.descendant(
      of: find.byTooltip('Apps'),
      matching: find.byType(AnimatedContainer),
    ),
  );
}

Color? _tileColor(WidgetTester tester, String id) {
  return _boxColor(
    tester,
    find.descendant(
      of: find.byKey(ValueKey('drawer_destination_$id')),
      matching: find.byType(AnimatedContainer),
    ),
  );
}

class _BarHarness {
  final selected = <int>[];
  int adds = 0;
  int apps = 0;
}

Future<_BarHarness> _pumpBar(
  WidgetTester tester, {
  int index = 0,
  bool dark = false,
  double width = 390,
}) async {
  _setSurface(tester, width, 844);
  final harness = _BarHarness();
  await tester.pumpWidget(
    _host(
      dark: dark,
      home: Scaffold(
        backgroundColor: dark ? AppColors.darkBackground : AppColors.cream,
        body: const SizedBox.expand(),
        bottomNavigationBar: FloatingBottomBar(
          currentIndex: index,
          onSelected: harness.selected.add,
          onAdd: () => harness.adds++,
          onOpenApps: () => harness.apps++,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return harness;
}

class _DrawerBox {
  AppDrawerResult? value;
}

Future<_DrawerBox> _openDrawer(
  WidgetTester tester, {
  double width = 390,
  double height = 844,
  bool dark = false,
  int branch = 0,
}) async {
  _setSurface(tester, width, height);
  final box = _DrawerBox();
  await tester.pumpWidget(
    _host(
      dark: dark,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                box.value = await showAppDrawer(context, currentBranch: branch);
              },
              child: const Text('open drawer'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open drawer'));
  await tester.pumpAndSettle();
  return box;
}

Future<void> _reopenDrawer(WidgetTester tester) async {
  await tester.tap(find.text('open drawer'));
  await tester.pumpAndSettle();
}

StatefulShellBranch _branch(String path, String label) {
  return StatefulShellBranch(
    routes: [
      GoRoute(path: path, builder: (_, _) => _BranchPage(label)),
    ],
  );
}

class _BranchPage extends StatelessWidget {
  const _BranchPage(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text(label)));
  }
}

GoRouter _buildRouter() {
  return GoRouter(
    initialLocation: '/home',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          _branch('/home', 'Home branch'),
          _branch('/transactions', 'Activity branch'),
          _branch('/budgets', 'Plan branch'),
          _branch('/reports', 'Insights branch'),
          _branch('/net-worth', 'Net worth branch'),
        ],
      ),
      for (final (path, label) in const [
        ('/accounts', 'Accounts page'),
        ('/upcoming', 'Upcoming page'),
        ('/payments', 'Payments page'),
        ('/categories', 'Categories page'),
        ('/merchants', 'Merchants page'),
        ('/profile', 'Profile page'),
        ('/settings', 'Settings page'),
        ('/notifications', 'Notifications page'),
        ('/settings/devices', 'Devices page'),
        ('/settings/theme', 'Appearance page'),
        ('/settings/currency', 'Currency page'),
        ('/settings/language', 'Language page'),
      ])
        GoRoute(path: path, builder: (_, _) => _BranchPage(label)),
    ],
  );
}

Future<GoRouter> _pumpShell(
  WidgetTester tester, {
  double width = 390,
  double height = 844,
  bool dark = false,
}) async {
  _setSurface(tester, width, height);
  final router = _buildRouter();
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentFirebaseUserProvider.overrideWithValue(null),
        profileProvider.overrideWith((ref) async => _user),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.dark : AppTheme.light,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  group('FloatingBottomBar', () {
    testWidgets('renders four tabs, add and apps triggers', (tester) async {
      await _pumpBar(tester);

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Activity'), findsOneWidget);
      expect(find.text('Net worth'), findsOneWidget);
      expect(find.text('Insights'), findsOneWidget);
      expect(find.text('Apps'), findsOneWidget);
      expect(find.byTooltip('Add transaction'), findsOneWidget);
      expect(find.byTooltip('Apps'), findsOneWidget);
      expect(
        tester.getSize(find.byType(FloatingBottomBar)).height,
        lessThan(110),
      );
    });

    testWidgets('taps report tab, add and apps actions', (tester) async {
      final harness = await _pumpBar(tester);

      await tester.tap(find.text('Activity'));
      await tester.tap(find.text('Net worth'));
      await tester.tap(find.text('Insights'));
      await tester.tap(find.text('Home'));
      await tester.tap(find.byTooltip('Add transaction'));
      await tester.tap(find.byTooltip('Apps'));
      await tester.pumpAndSettle();

      expect(harness.selected, [1, 4, 3, 0]);
      expect(harness.adds, 1);
      expect(harness.apps, 1);
    });

    testWidgets('highlights the apps trigger on the plan branch', (
      tester,
    ) async {
      await _pumpBar(tester, index: 2);
      expect(_appsFill(tester), AppColors.iris);

      await _pumpBar(tester, index: 0);
      expect(_appsFill(tester), isNot(AppColors.iris));
    });

    testWidgets('dark theme uses the deeper iris ink for the active apps', (
      tester,
    ) async {
      await _pumpBar(tester, index: 2, dark: true);
      expect(_appsFill(tester), AppColors.irisInk);

      await _pumpBar(tester, index: 4, dark: true);
      expect(_appsFill(tester), isNot(AppColors.irisInk));
    });

    testWidgets('fits compact 320px phones for every branch', (tester) async {
      for (final index in [0, 1, 2, 3, 4]) {
        await _pumpBar(tester, index: index, width: 320);
        expect(tester.takeException(), isNull, reason: 'branch $index');
      }
    });
  });

  group('AppDrawerSheet', () {
    testWidgets('shows profile, quick actions and every destination', (
      tester,
    ) async {
      await _openDrawer(tester);

      expect(find.text('Apps'), findsOneWidget);
      expect(find.text('SO'), findsOneWidget);
      expect(find.text('Sajib Orpio'), findsOneWidget);
      expect(find.text('sajib@example.com'), findsOneWidget);
      expect(find.text('QUICK ACTIONS'), findsOneWidget);
      expect(find.text('MONEY'), findsOneWidget);
      expect(find.text('YOU'), findsOneWidget);
      expect(find.text('Add expense'), findsOneWidget);
      expect(find.text('Add income'), findsOneWidget);
      expect(find.text('Transfer'), findsOneWidget);

      for (final id in const [
        'accounts',
        'transactions',
        'budgets',
        'net_worth',
        'insights',
        'upcoming',
        'payments',
        'categories',
        'merchants',
        'settings',
        'notifications',
        'devices',
        'appearance',
        'currency',
        'language',
      ]) {
        expect(
          find.byKey(ValueKey('drawer_destination_$id')),
          findsOneWidget,
          reason: id,
        );
      }
    });

    testWidgets('search filters by label and keyword, clears and shows empty', (
      tester,
    ) async {
      await _openDrawer(tester);

      await tester.enterText(find.byType(TextField), 'budget');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('drawer_destination_budgets')), findsOneWidget);
      expect(find.byKey(const ValueKey('drawer_destination_accounts')), findsNothing);
      expect(find.text('QUICK ACTIONS'), findsNothing);

      await tester.enterText(find.byType(TextField), 'dark');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('drawer_destination_appearance')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('drawer_destination_budgets')), findsNothing);

      await tester.enterText(find.byType(TextField), 'zzzz');
      await tester.pumpAndSettle();
      expect(find.text('No matches found'), findsOneWidget);
      expect(find.text('Try a different name or keyword.'), findsOneWidget);
      expect(find.byKey(const ValueKey('drawer_destination_accounts')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('drawer_clear_search')));
      await tester.pumpAndSettle();
      expect(find.text('QUICK ACTIONS'), findsOneWidget);
      expect(find.byKey(const ValueKey('drawer_destination_accounts')), findsOneWidget);
      expect(find.text('No matches found'), findsNothing);
    });

    testWidgets('destination tiles resolve to branches or pushed routes', (
      tester,
    ) async {
      final box = await _openDrawer(tester);

      await tester.tap(find.byKey(const ValueKey('drawer_destination_accounts')));
      await tester.pumpAndSettle();
      expect(box.value, isA<AppDrawerRoute>());
      expect((box.value! as AppDrawerRoute).path, '/accounts');
      expect(find.text('QUICK ACTIONS'), findsNothing);

      await _reopenDrawer(tester);
      await tester.tap(find.byKey(const ValueKey('drawer_destination_budgets')));
      await tester.pumpAndSettle();
      expect(box.value, isA<AppDrawerBranch>());
      expect((box.value! as AppDrawerBranch).index, 2);

      await _reopenDrawer(tester);
      await tester.tap(find.byKey(const ValueKey('drawer_destination_transactions')));
      await tester.pumpAndSettle();
      expect(box.value, isA<AppDrawerBranch>());
      expect((box.value! as AppDrawerBranch).index, 1);

      await _reopenDrawer(tester);
      await tester.tap(find.byKey(const ValueKey('drawer_destination_net_worth')));
      await tester.pumpAndSettle();
      expect(box.value, isA<AppDrawerBranch>());
      expect((box.value! as AppDrawerBranch).index, 4);
    });

    testWidgets('quick actions and profile header resolve their results', (
      tester,
    ) async {
      final box = await _openDrawer(tester);

      final quickActions = const [
        ('drawer_quick_expense', 'expense'),
        ('drawer_quick_income', 'income'),
        ('drawer_quick_transfer', 'transfer'),
      ];
      for (var i = 0; i < quickActions.length; i++) {
        if (i > 0) await _reopenDrawer(tester);
        final (key, type) = quickActions[i];
        await tester.tap(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
        expect(box.value, isA<AppDrawerQuickAdd>());
        expect((box.value! as AppDrawerQuickAdd).type.name, type);
      }

      await _reopenDrawer(tester);
      await tester.tap(find.text('Sajib Orpio'));
      await tester.pumpAndSettle();
      expect(box.value, isA<AppDrawerRoute>());
      expect((box.value! as AppDrawerRoute).path, '/profile');
    });

    testWidgets('sign out and close resolve correctly', (tester) async {
      final box = await _openDrawer(tester);

      await tester.ensureVisible(find.text('Sign out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(box.value, isA<AppDrawerSignOut>());

      await _reopenDrawer(tester);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(box.value, isNull);
      expect(find.text('QUICK ACTIONS'), findsNothing);
    });

    testWidgets('marks the active branch tile', (tester) async {
      await _openDrawer(tester, branch: 2);

      expect(_tileColor(tester, 'budgets'), AppTheme.light.colorScheme.primary);
      expect(_tileColor(tester, 'accounts'), AppTheme.light.colorScheme.surface);
    });

    testWidgets('marks the active branch tile in dark mode', (tester) async {
      await _openDrawer(tester, branch: 4, dark: true);

      expect(
        _tileColor(tester, 'net_worth'),
        AppTheme.dark.colorScheme.primary,
      );
      expect(_tileColor(tester, 'accounts'), AppTheme.dark.colorScheme.surface);
    });

    testWidgets('scrolls to the end on compact 320x640 screens', (
      tester,
    ) async {
      await _openDrawer(tester, width: 320, height: 640);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.text('Sign out')).bottom,
        lessThanOrEqualTo(640),
      );
    });
  });

  group('MainShell', () {
    testWidgets('switches branches from the floating dock', (tester) async {
      await _pumpShell(tester);

      expect(find.text('Home branch'), findsOneWidget);
      expect(find.byTooltip('Add transaction'), findsOneWidget);
      // The page body must stay visible above the floating dock.
      expect(
        tester.getRect(find.text('Home branch')).bottom,
        lessThan(tester.getRect(find.byType(FloatingBottomBar)).top),
      );

      await tester.tap(find.text('Activity'));
      await tester.pumpAndSettle();
      expect(find.text('Activity branch'), findsOneWidget);

      await tester.tap(find.text('Net worth'));
      await tester.pumpAndSettle();
      expect(find.text('Net worth branch'), findsOneWidget);

      await tester.tap(find.text('Insights'));
      await tester.pumpAndSettle();
      expect(find.text('Insights branch'), findsOneWidget);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Home branch'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Apps opens the drawer and switches to the plan branch', (
      tester,
    ) async {
      final router = await _pumpShell(tester);

      expect(_appsFill(tester), isNot(AppColors.iris));

      await tester.tap(find.byTooltip('Apps'));
      await tester.pumpAndSettle();
      expect(find.text('Sajib Orpio'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('drawer_destination_budgets')));
      await tester.pumpAndSettle();

      expect(find.text('Plan branch'), findsOneWidget);
      expect(find.text('QUICK ACTIONS'), findsNothing);
      expect(_appsFill(tester), AppColors.iris);
      expect(router.state.uri.path, '/budgets');

      await tester.tap(find.byTooltip('Apps'));
      await tester.pumpAndSettle();
      expect(_tileColor(tester, 'budgets'), AppTheme.light.colorScheme.primary);
    });

    testWidgets('pushed drawer destinations open above the shell and pop back', (
      tester,
    ) async {
      final router = await _pumpShell(tester);

      await tester.tap(find.byTooltip('Apps'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('drawer_destination_accounts')));
      await tester.pumpAndSettle();

      expect(find.text('Accounts page'), findsOneWidget);
      expect(router.state.uri.path, '/accounts');

      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Home branch'), findsOneWidget);
      expect(_appsFill(tester), isNot(AppColors.iris));
    });

    testWidgets('profile header in the drawer opens the profile page', (
      tester,
    ) async {
      final router = await _pumpShell(tester);

      await tester.tap(find.byTooltip('Apps'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sajib Orpio'));
      await tester.pumpAndSettle();

      expect(find.text('Profile page'), findsOneWidget);
      expect(router.state.uri.path, '/profile');
    });

    testWidgets('shell and drawer fit compact 320x640 screens', (tester) async {
      await _pumpShell(tester, width: 320, height: 640);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Apps'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('dark theme shell highlights the apps trigger on plan', (
      tester,
    ) async {
      await _pumpShell(tester, dark: true);

      await tester.tap(find.byTooltip('Apps'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('drawer_destination_budgets')));
      await tester.pumpAndSettle();

      expect(find.text('Plan branch'), findsOneWidget);
      expect(_appsFill(tester), AppColors.irisInk);
    });
  });
}
