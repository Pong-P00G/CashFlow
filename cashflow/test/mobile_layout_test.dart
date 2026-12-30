import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cashflow/core/theme/app_theme.dart';
import 'package:cashflow/features/accounts/accounts_screen.dart';
import 'package:cashflow/features/auth/login_screen.dart';
import 'package:cashflow/features/budgets/budgets_screen.dart';
import 'package:cashflow/features/categories/categories_screen.dart';
import 'package:cashflow/features/home/home_screen.dart';
import 'package:cashflow/features/merchants/merchants_screen.dart';
import 'package:cashflow/features/net_worth/net_worth_screen.dart';
import 'package:cashflow/features/payments/payment_history_screen.dart';
import 'package:cashflow/features/profile/profile_screen.dart';
import 'package:cashflow/features/reports/reports_screen.dart';
import 'package:cashflow/features/settings/devices_screen.dart';
import 'package:cashflow/features/settings/settings_screen.dart';
import 'package:cashflow/features/transactions/transaction_details_screen.dart';
import 'package:cashflow/features/transactions/transaction_form_screen.dart';
import 'package:cashflow/features/transactions/transactions_screen.dart';
import 'package:cashflow/models/account.dart';
import 'package:cashflow/models/app_user.dart';
import 'package:cashflow/models/budget.dart';
import 'package:cashflow/models/category.dart';
import 'package:cashflow/models/enums.dart';
import 'package:cashflow/models/savings_goal.dart';
import 'package:cashflow/models/transaction.dart';
import 'package:cashflow/models/workspace.dart';
import 'package:cashflow/providers/auth_providers.dart';
import 'package:cashflow/providers/core_providers.dart';
import 'package:cashflow/providers/device_providers.dart';
import 'package:cashflow/providers/finance_providers.dart';
import 'package:cashflow/providers/merchant_providers.dart';
import 'package:cashflow/providers/upcoming_providers.dart';

/// Mobile layout regression tests: every screen is rendered at a compact
/// 320x640 size and a standard 390x844 size with realistic fixture data.
/// Flutter overflow errors fail the test automatically via `takeException`.
final _now = DateTime.now();

class _Accounts extends AccountsController {
  @override
  Future<List<Account>> build() async => const [
    Account(
      accountId: 1,
      accountName: 'Everyday Checking',
      accountType: AccountType.bank,
      currencyCode: 'USD',
      openingBalance: 4250,
      color: '#6558F5',
    ),
    Account(
      accountId: 2,
      accountName: 'Cash Wallet',
      accountType: AccountType.wallet,
      currencyCode: 'USD',
      openingBalance: 180,
      color: '#15B77E',
    ),
    Account(
      accountId: 3,
      accountName: 'Travel Card',
      accountType: AccountType.creditCard,
      currencyCode: 'USD',
      openingBalance: 0,
      color: '#FF6B4A',
    ),
  ];
}

class _Categories extends CategoriesController {
  @override
  Future<List<Category>> build() async => const [
    Category(
      categoryId: 1,
      categoryName: 'Salary',
      categoryType: CategoryType.income,
      color: '#15B77E',
      icon: 'payments',
    ),
    Category(
      categoryId: 2,
      categoryName: 'Freelance',
      categoryType: CategoryType.income,
      color: '#2FA8FF',
      icon: 'work',
    ),
    Category(
      categoryId: 3,
      categoryName: 'Rent',
      categoryType: CategoryType.expense,
      color: '#6558F5',
      icon: 'home',
    ),
    Category(
      categoryId: 4,
      categoryName: 'Groceries',
      categoryType: CategoryType.expense,
      color: '#15B77E',
      icon: 'shopping_cart',
    ),
    Category(
      categoryId: 5,
      categoryName: 'Dining out',
      categoryType: CategoryType.expense,
      color: '#FF6B4A',
      icon: 'restaurant',
    ),
    Category(
      categoryId: 6,
      categoryName: 'Transport',
      categoryType: CategoryType.expense,
      color: '#2FA8FF',
      icon: 'directions_car',
    ),
    Category(
      categoryId: 7,
      categoryName: 'Entertainment',
      categoryType: CategoryType.expense,
      color: '#F6A723',
      icon: 'movie',
    ),
  ];
}

TransactionModel _tx(
  int id,
  int accountId,
  int categoryId,
  TransactionType type,
  double amount,
  String title,
  int daysAgo,
  PaymentMethod method, {
  String? merchant,
}) {
  return TransactionModel(
    id: id,
    userId: 1,
    accountId: accountId,
    categoryId: categoryId,
    type: type,
    amount: amount,
    currencyCode: 'USD',
    paymentMethod: method,
    transactionDate: _now.subtract(Duration(days: daysAgo)),
    description: title,
    merchantName: merchant,
  );
}

class _Transactions extends TransactionsController {
  @override
  Future<List<TransactionModel>> build() async {
    final list = <TransactionModel>[
      _tx(
        1,
        1,
        1,
        TransactionType.income,
        5200,
        'Monthly salary',
        2,
        PaymentMethod.bankTransfer,
      ),
      _tx(
        2,
        1,
        3,
        TransactionType.expense,
        1850,
        'Apartment rent',
        5,
        PaymentMethod.bankTransfer,
      ),
      _tx(
        3,
        1,
        4,
        TransactionType.expense,
        142.35,
        'Whole Foods Market',
        1,
        PaymentMethod.debitCard,
        merchant: 'Whole Foods',
      ),
      _tx(
        4,
        3,
        5,
        TransactionType.expense,
        38.50,
        'Blue Bottle Coffee',
        0,
        PaymentMethod.creditCard,
        merchant: 'Blue Bottle',
      ),
      _tx(
        5,
        2,
        6,
        TransactionType.expense,
        24.00,
        'City Metro',
        3,
        PaymentMethod.cash,
      ),
      _tx(
        6,
        1,
        7,
        TransactionType.expense,
        15.99,
        'Streaming subscription',
        4,
        PaymentMethod.creditCard,
      ),
    ];
    for (var m = 1; m <= 5; m++) {
      final base = DateTime(_now.year, _now.month - m, 10);
      list.add(
        TransactionModel(
          id: 100 + m,
          userId: 1,
          accountId: 1,
          categoryId: 1,
          type: TransactionType.income,
          amount: 4200 + m * 110.0,
          currencyCode: 'USD',
          paymentMethod: PaymentMethod.bankTransfer,
          transactionDate: base,
          description: 'Monthly salary',
        ),
      );
      list.add(
        TransactionModel(
          id: 200 + m,
          userId: 1,
          accountId: 1,
          categoryId: 4,
          type: TransactionType.expense,
          amount: 2600 + m * 180.0,
          currencyCode: 'USD',
          paymentMethod: PaymentMethod.debitCard,
          transactionDate: base.add(const Duration(days: 2)),
          description: 'Monthly spending',
        ),
      );
    }
    return list;
  }
}

class _Budgets extends BudgetsController {
  @override
  Future<List<Budget>> build() async => [
    Budget(
      budgetId: 1,
      userId: 1,
      categoryId: 4,
      budgetName: 'Groceries',
      budgetType: BudgetPeriodType.monthly,
      amount: 600,
      currencyCode: 'USD',
      startDate: DateTime(_now.year, _now.month, 1),
      endDate: DateTime(_now.year, _now.month + 1, 1),
    ),
    Budget(
      budgetId: 2,
      userId: 1,
      categoryId: 5,
      budgetName: 'Dining out',
      budgetType: BudgetPeriodType.monthly,
      amount: 250,
      currencyCode: 'USD',
      startDate: DateTime(_now.year, _now.month, 1),
      endDate: DateTime(_now.year, _now.month + 1, 1),
    ),
  ];
}

class _Goals extends GoalsController {
  @override
  Future<List<SavingsGoal>> build() async => [
    SavingsGoal(
      goalId: 1,
      userId: 1,
      goalName: 'Japan adventure',
      targetAmount: 7000,
      currentAmount: 4760,
      currencyCode: 'USD',
      targetDate: _now.add(const Duration(days: 120)),
    ),
    SavingsGoal(
      goalId: 2,
      userId: 1,
      goalName: 'Emergency fund',
      targetAmount: 10000,
      currentAmount: 6200,
      currencyCode: 'USD',
      targetDate: _now.add(const Duration(days: 240)),
    ),
  ];
}

class _Bills extends BillsController {
  @override
  Future<List<BillRecord>> build() async => [
    BillRecord(
      billId: 1,
      name: 'Apartment rent',
      expectedAmount: 1850,
      currencyCode: 'USD',
      accountId: 1,
      frequency: 'monthly',
      nextDueDate: _now.add(const Duration(days: 5)),
    ),
  ];
}

class _BillPayments extends BillPaymentsController {
  @override
  Future<List<BillPaymentRecord>> build() async => [
    BillPaymentRecord(
      billPaymentId: 1,
      billId: 1,
      dueDate: _now.subtract(const Duration(days: 2)),
      amount: 1850,
      currencyCode: 'USD',
      status: 'success',
      transactionId: 3,
      confirmationCode: 'CF-3',
      paidAt: _now.subtract(const Duration(days: 2)),
    ),
    BillPaymentRecord(
      billPaymentId: 2,
      billId: 1,
      dueDate: _now.add(const Duration(days: 25)),
      amount: 1850,
      currencyCode: 'USD',
      status: 'pending',
    ),
  ];
}

class _Merchants extends MerchantsController {
  @override
  Future<List<MerchantRecord>> build() async => const [
    MerchantRecord(
      merchantId: 1,
      name: 'Whole Foods',
      website: 'wholefoods.com',
      phone: '+1 555 0100',
      email: 'hello@wholefoods.com',
      notes: 'Weekly groceries',
    ),
    MerchantRecord(merchantId: 2, name: 'Blue Bottle', isActive: false),
  ];
}

class _Devices extends DevicesController {
  @override
  Future<List<DeviceRecord>> build() async => [
    DeviceRecord(
      deviceId: 1,
      deviceName: 'Pixel 9 Pro',
      platform: 'android',
      isActive: true,
      lastSeenAt: _now.subtract(const Duration(hours: 2)),
    ),
    DeviceRecord(
      deviceId: 2,
      deviceName: 'Work MacBook',
      platform: 'macos',
      isActive: false,
      lastSeenAt: _now.subtract(const Duration(days: 9)),
    ),
  ];
}

Future<void> _loadFonts() async {
  final loader = FontLoader('Inter');
  for (final file in [
    'Inter-Regular.ttf',
    'Inter-Medium.ttf',
    'Inter-SemiBold.ttf',
    'Inter-Bold.ttf',
  ]) {
    loader.addFont(rootBundle.load('assets/fonts/$file'));
  }
  await loader.load();
  final icons = FontLoader('MaterialIcons');
  icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

Future<void> _pumpScreen(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        firebaseInitializedProvider.overrideWithValue(true),
        accountsControllerProvider.overrideWith(_Accounts.new),
        categoriesControllerProvider.overrideWith(_Categories.new),
        transactionsControllerProvider.overrideWith(_Transactions.new),
        budgetsControllerProvider.overrideWith(_Budgets.new),
        goalsControllerProvider.overrideWith(_Goals.new),
        profileProvider.overrideWith(
          (ref) async => const AppUser(
            userId: 42,
            username: 'Alex Morgan',
            email: 'alex.morgan@example.com',
            phoneNumber: '+1 555 0142',
            isVerified: true,
          ),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: child,
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(_loadFonts);

  const compact = Size(320, 640);

  testWidgets('home renders at compact and standard widths', (tester) async {
    await _pumpScreen(tester, const HomeScreen());
    expect(find.text('Total balance'), findsOneWidget);
    await _pumpScreen(tester, const HomeScreen(), size: compact);
    expect(find.text('My accounts'), findsOneWidget);
    expect(find.text('Quick actions'), findsOneWidget);
  });

  testWidgets('net worth renders at compact and standard widths', (
    tester,
  ) async {
    await _pumpScreen(tester, const NetWorthScreen());
    expect(find.text('Net worth'), findsOneWidget);
    expect(find.text('Assets'), findsWidgets);
    await _pumpScreen(tester, const NetWorthScreen(), size: compact);
    expect(find.text('Liabilities'), findsWidgets);
    expect(find.text('Everyday Checking'), findsOneWidget);
  });

  testWidgets('payment history renders at compact and standard widths', (
    tester,
  ) async {
    Widget history() => ProviderScope(
      overrides: [
        billsControllerProvider.overrideWith(_Bills.new),
        billPaymentsControllerProvider.overrideWith(_BillPayments.new),
      ],
      child: const PaymentHistoryScreen(),
    );
    await _pumpScreen(tester, history());
    expect(find.text('Payment history'), findsOneWidget);
    expect(find.text('Apartment rent'), findsWidgets);
    await _pumpScreen(tester, history(), size: compact);
    expect(find.text('PAID THIS MONTH'), findsOneWidget);
  });

  testWidgets('merchants renders at compact and standard widths', (
    tester,
  ) async {
    Widget merchants() => ProviderScope(
      overrides: [
        merchantsControllerProvider.overrideWith(_Merchants.new),
      ],
      child: const MerchantsScreen(),
    );
    await _pumpScreen(tester, merchants());
    expect(find.text('Merchants'), findsWidgets);
    expect(find.text('Whole Foods'), findsOneWidget);
    await _pumpScreen(tester, merchants(), size: compact);
    expect(find.text('Blue Bottle'), findsOneWidget);
  });

  testWidgets('devices renders at compact and standard widths', (
    tester,
  ) async {
    Widget devices() => ProviderScope(
      overrides: [devicesControllerProvider.overrideWith(_Devices.new)],
      child: const DevicesScreen(),
    );
    await _pumpScreen(tester, devices());
    expect(find.text('Devices'), findsOneWidget);
    expect(find.text('Pixel 9 Pro'), findsOneWidget);
    await _pumpScreen(tester, devices(), size: compact);
    expect(find.text('Work MacBook'), findsOneWidget);
  });

  testWidgets('reports renders at compact and standard widths', (tester) async {
    await _pumpScreen(tester, const ReportsScreen());
    expect(find.text('Category breakdown'), findsOneWidget);
    await _pumpScreen(tester, const ReportsScreen(), size: compact);
    expect(find.text('Last 6 months'), findsOneWidget);
  });

  testWidgets('plan renders at compact and standard widths', (tester) async {
    await _pumpScreen(tester, const BudgetsScreen());
    expect(find.text('My Plan'), findsOneWidget);
    await _pumpScreen(tester, const BudgetsScreen(), size: compact);
    expect(find.text('Savings goals'), findsOneWidget);
    expect(find.text('Add goal'), findsOneWidget);
  });

  testWidgets('transactions renders at compact and standard widths', (
    tester,
  ) async {
    await _pumpScreen(tester, const TransactionsScreen());
    expect(find.text('Blue Bottle Coffee'), findsOneWidget);
    await _pumpScreen(tester, const TransactionsScreen(), size: compact);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('profile renders at compact and standard widths', (tester) async {
    await _pumpScreen(tester, const ProfileScreen());
    expect(find.text('Alex Morgan'), findsWidgets);
    await _pumpScreen(tester, const ProfileScreen(), size: compact);
    expect(find.text('Overview'), findsOneWidget);
  });

  testWidgets('settings renders at compact and standard widths', (
    tester,
  ) async {
    await _pumpScreen(tester, const SettingsScreen());
    expect(find.text('PREFERENCES'), findsOneWidget);
    await _pumpScreen(tester, const SettingsScreen(), size: compact);
    await tester.scrollUntilVisible(
      find.text('Sign out'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets('accounts and categories render at compact width', (
    tester,
  ) async {
    await _pumpScreen(tester, const AccountsScreen(), size: compact);
    expect(find.text('Everyday Checking'), findsOneWidget);
    await _pumpScreen(tester, const CategoriesScreen(), size: compact);
    expect(find.text('Dining out'), findsOneWidget);
  });

  testWidgets('login renders at compact width', (tester) async {
    await _pumpScreen(tester, const LoginScreen(), size: const Size(320, 568));
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('transaction form selector fits compact width', (tester) async {
    await _pumpScreen(tester, const TransactionFormScreen(), size: compact);
    expect(find.text('Expense'), findsOneWidget);
    expect(find.text('Income'), findsOneWidget);
    expect(find.text('Transfer'), findsOneWidget);

    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('transaction details render at compact and standard widths', (
    tester,
  ) async {
    final expense = _tx(
      4,
      3,
      5,
      TransactionType.expense,
      38.50,
      'Blue Bottle Coffee',
      0,
      PaymentMethod.creditCard,
    );
    await _pumpScreen(tester, TransactionDetailsScreen(transaction: expense));
    expect(find.text('Transaction details'), findsOneWidget);
    expect(find.text('Delete transaction'), findsOneWidget);

    final income = _tx(
      1,
      1,
      1,
      TransactionType.income,
      5200,
      'Monthly salary',
      2,
      PaymentMethod.bankTransfer,
    );
    await _pumpScreen(
      tester,
      TransactionDetailsScreen(transaction: income),
      size: compact,
    );
    expect(find.text('Salary'), findsWidgets);
  });
}
