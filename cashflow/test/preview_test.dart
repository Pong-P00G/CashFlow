import 'dart:io';

import 'package:cashflow/core/config/app_config.dart';
import 'package:cashflow/core/theme/app_theme.dart';
import 'package:cashflow/features/auth/login_screen.dart';
import 'package:cashflow/features/budgets/budgets_screen.dart';
import 'package:cashflow/features/home/home_screen.dart';
import 'package:cashflow/features/investment/investments_screen.dart';
import 'package:cashflow/features/onboarding/onboarding_screen.dart';
import 'package:cashflow/features/reports/reports_screen.dart';
import 'package:cashflow/features/transactions/transaction_details_screen.dart';
import 'package:cashflow/features/transactions/transactions_screen.dart';
import 'package:cashflow/models/account.dart';
import 'package:cashflow/models/app_user.dart';
import 'package:cashflow/models/budget.dart';
import 'package:cashflow/models/category.dart';
import 'package:cashflow/models/enums.dart';
import 'package:cashflow/models/investment.dart';
import 'package:cashflow/models/savings_goal.dart';
import 'package:cashflow/models/transaction.dart';
import 'package:cashflow/providers/auth_providers.dart';
import 'package:cashflow/providers/core_providers.dart';
import 'package:cashflow/providers/finance_providers.dart';
import 'package:cashflow/providers/investment_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime.now();
DateTime _day(int day, {int? monthOffset, int hour = 10, int minute = 30}) {
  return DateTime(_now.year, _now.month - (monthOffset ?? 0), day, hour, minute);
}

final _accounts = [
  const Account(
    accountId: 1,
    accountName: 'Everyday Checking',
    accountType: AccountType.bank,
    currencyCode: 'USD',
    openingBalance: 3200,
    color: '#3F5BF6',
  ),
  const Account(
    accountId: 2,
    accountName: 'Rainy Day Savings',
    accountType: AccountType.wallet,
    currencyCode: 'USD',
    openingBalance: 1800,
    color: '#15B77E',
  ),
  const Account(
    accountId: 3,
    accountName: 'Travel Card',
    accountType: AccountType.creditCard,
    currencyCode: 'USD',
    openingBalance: 420,
    color: '#F6A723',
  ),
];

final _categories = [
  const Category(categoryId: 1, categoryName: 'Groceries', categoryType: CategoryType.expense, icon: 'groceries', color: '#FF6B4A'),
  const Category(categoryId: 2, categoryName: 'Dining', categoryType: CategoryType.expense, icon: 'restaurant', color: '#F6A723'),
  const Category(categoryId: 3, categoryName: 'Transport', categoryType: CategoryType.expense, icon: 'transport', color: '#3F5BF6'),
  const Category(categoryId: 4, categoryName: 'Shopping', categoryType: CategoryType.expense, icon: 'shopping', color: '#EC4899'),
  const Category(categoryId: 5, categoryName: 'Bills', categoryType: CategoryType.expense, icon: 'bills', color: '#5B5BF0'),
  const Category(categoryId: 6, categoryName: 'Subscriptions', categoryType: CategoryType.expense, icon: 'entertainment', color: '#2FA8FF'),
  const Category(categoryId: 7, categoryName: 'Salary', categoryType: CategoryType.income, icon: 'salary', color: '#15B77E'),
  const Category(categoryId: 8, categoryName: 'Freelance', categoryType: CategoryType.income, icon: 'work', color: '#3F5BF6'),
  const Category(categoryId: 9, categoryName: 'Transfer', categoryType: CategoryType.transfer, icon: 'transfer', color: '#5B5BF0'),
];

TransactionModel _tx({
  required int id,
  required int categoryId,
  required TransactionType type,
  required double amount,
  required DateTime date,
  required String description,
  int accountId = 1,
  PaymentMethod payment = PaymentMethod.debitCard,
  String? merchant,
  String? note,
  TransactionStatus status = TransactionStatus.posted,
  int? destinationAccountId,
}) {
  return TransactionModel(
    id: id,
    userId: 1,
    accountId: accountId,
    categoryId: categoryId,
    destinationAccountId: destinationAccountId,
    type: type,
    amount: amount,
    currencyCode: 'USD',
    paymentMethod: payment,
    transactionDate: date,
    description: description,
    merchantName: merchant,
    status: status,
    note: note,
  );
}

final _transactions = [
  _tx(id: 1, categoryId: 7, type: TransactionType.income, amount: 4200, date: _day(1, hour: 9, minute: 0), description: 'Monthly Salary', merchant: 'Acme Studio', payment: PaymentMethod.bankTransfer),
  _tx(id: 2, categoryId: 8, type: TransactionType.income, amount: 850, date: _day(12, hour: 14, minute: 15), description: 'Brand Design Project', merchant: 'Northwind Co.', payment: PaymentMethod.bankTransfer),
  _tx(id: 3, categoryId: 1, type: TransactionType.expense, amount: 86.40, date: _day(24, hour: 18, minute: 42), description: 'Whole Foods Market', merchant: 'Whole Foods', payment: PaymentMethod.creditCard, note: 'Weekly groceries'),
  _tx(id: 4, categoryId: 2, type: TransactionType.expense, amount: 6.75, date: _day(24, hour: 8, minute: 15), description: 'Blue Bottle Coffee', merchant: 'Blue Bottle', payment: PaymentMethod.mobileMoney),
  _tx(id: 5, categoryId: 3, type: TransactionType.expense, amount: 18.20, date: _day(23, hour: 19, minute: 5), description: 'Uber Ride Home', merchant: 'Uber', payment: PaymentMethod.creditCard),
  _tx(id: 6, categoryId: 4, type: TransactionType.expense, amount: 124.99, date: _day(21, hour: 11, minute: 20), description: 'Amazon Order', merchant: 'Amazon', payment: PaymentMethod.creditCard),
  _tx(id: 7, categoryId: 5, type: TransactionType.expense, amount: 92.50, date: _day(18, hour: 7, minute: 0), description: 'Electric Bill', merchant: 'City Power', payment: PaymentMethod.bankTransfer),
  _tx(id: 8, categoryId: 6, type: TransactionType.expense, amount: 11.99, date: _day(15, hour: 6, minute: 30), description: 'Spotify Premium', merchant: 'Spotify', payment: PaymentMethod.debitCard),
  _tx(id: 9, categoryId: 1, type: TransactionType.expense, amount: 54.30, date: _day(10, hour: 17, minute: 45), description: "Trader Joe's", merchant: "Trader Joe's", payment: PaymentMethod.debitCard),
  _tx(id: 10, categoryId: 2, type: TransactionType.expense, amount: 68.00, date: _day(7, hour: 20, minute: 10), description: 'Dinner with friends', merchant: 'Osteria Nova', payment: PaymentMethod.creditCard),
  _tx(id: 11, categoryId: 6, type: TransactionType.expense, amount: 15.49, date: _day(4, hour: 6, minute: 0), description: 'Netflix', merchant: 'Netflix', payment: PaymentMethod.debitCard),
  _tx(id: 12, categoryId: 1, type: TransactionType.expense, amount: 320.0, date: _day(14, monthOffset: 1), description: 'Groceries', payment: PaymentMethod.debitCard),
  _tx(id: 13, categoryId: 2, type: TransactionType.expense, amount: 140.0, date: _day(12, monthOffset: 1), description: 'Dining out', payment: PaymentMethod.creditCard),
  _tx(id: 14, categoryId: 5, type: TransactionType.expense, amount: 180.0, date: _day(3, monthOffset: 1), description: 'Utilities', payment: PaymentMethod.bankTransfer),
  _tx(id: 15, categoryId: 7, type: TransactionType.income, amount: 4200, date: _day(1, monthOffset: 1), description: 'Monthly Salary', payment: PaymentMethod.bankTransfer),
  _tx(id: 16, categoryId: 1, type: TransactionType.expense, amount: 290.0, date: _day(10, monthOffset: 2), description: 'Groceries', payment: PaymentMethod.debitCard),
  _tx(id: 17, categoryId: 4, type: TransactionType.expense, amount: 210.0, date: _day(8, monthOffset: 2), description: 'Shopping', payment: PaymentMethod.creditCard),
  _tx(id: 18, categoryId: 7, type: TransactionType.income, amount: 4200, date: _day(1, monthOffset: 2), description: 'Monthly Salary', payment: PaymentMethod.bankTransfer),
  _tx(id: 19, categoryId: 3, type: TransactionType.expense, amount: 140.0, date: _day(12, monthOffset: 3), description: 'Transport', payment: PaymentMethod.creditCard),
  _tx(id: 20, categoryId: 7, type: TransactionType.income, amount: 4200, date: _day(1, monthOffset: 3), description: 'Monthly Salary', payment: PaymentMethod.bankTransfer),
];

final _budgets = [
  Budget(budgetId: 1, userId: 1, categoryId: 1, budgetName: 'Groceries', budgetType: BudgetPeriodType.monthly, amount: 300, currencyCode: 'USD', startDate: DateTime(_now.year, _now.month, 1), endDate: DateTime(_now.year, _now.month + 1, 0)),
  Budget(budgetId: 2, userId: 1, categoryId: 2, budgetName: 'Dining out', budgetType: BudgetPeriodType.monthly, amount: 100, currencyCode: 'USD', startDate: DateTime(_now.year, _now.month, 1), endDate: DateTime(_now.year, _now.month + 1, 0)),
  Budget(budgetId: 3, userId: 1, categoryId: 4, budgetName: 'Shopping', budgetType: BudgetPeriodType.monthly, amount: 200, currencyCode: 'USD', startDate: DateTime(_now.year, _now.month, 1), endDate: DateTime(_now.year, _now.month + 1, 0)),
];

final _goals = [
  SavingsGoal(goalId: 1, userId: 1, goalName: 'Emergency Fund', targetAmount: 7000, currentAmount: 4800, currencyCode: 'USD', targetDate: _now.add(const Duration(days: 120))),
  SavingsGoal(goalId: 2, userId: 1, goalName: 'Kyoto Trip', targetAmount: 3000, currentAmount: 1250, currencyCode: 'USD', targetDate: _now.add(const Duration(days: 210))),
];

class _FakeAccounts extends AccountsController {
  @override
  Future<List<Account>> build() async => _accounts;
}

class _FakeCategories extends CategoriesController {
  @override
  Future<List<Category>> build() async => _categories;
}

class _FakeTransactions extends TransactionsController {
  @override
  Future<List<TransactionModel>> build() async => _transactions;
}

class _FakeBudgets extends BudgetsController {
  @override
  Future<List<Budget>> build() async => _budgets;
}

class _FakeGoals extends GoalsController {
  @override
  Future<List<SavingsGoal>> build() async => _goals;
}

final _investments = [
  InvestmentModel(
    id: '1',
    ticker: 'AAPL',
    name: 'Apple Inc.',
    type: InvestmentType.stock,
    shares: 10,
    buyPrice: 150,
    currentPrice: 200,
    currency: 'USD',
    addedDate: DateTime(2026, 1, 15),
  ),
  InvestmentModel(
    id: '2',
    ticker: 'BTC',
    name: 'Bitcoin',
    type: InvestmentType.crypto,
    shares: 0.5,
    buyPrice: 20000,
    currentPrice: 30000,
    currency: 'USD',
    addedDate: DateTime(2026, 2, 1),
  ),
];

const _emptyInvestments = <InvestmentModel>[];

class _FakeInvestments extends InvestmentController {
  _FakeInvestments(this._items);

  final List<InvestmentModel> _items;

  @override
  Future<List<InvestmentModel>> build() async => _items;
}

Future<SharedPreferences> _prefs() async {
  SharedPreferences.setMockInitialValues({
    AppConfig.currencyKey: 'USD',
    AppConfig.onboardingSeenKey: false,
  });
  return SharedPreferences.getInstance();
}

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  bool settle = true,
  double width = 390,
  bool dark = false,
  List<InvestmentModel>? investments,
}) async {
  final prefs = await _prefs();
  tester.view.physicalSize = Size(width * 2, 844 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        firebaseInitializedProvider.overrideWithValue(true),
        accountsControllerProvider.overrideWith(_FakeAccounts.new),
        categoriesControllerProvider.overrideWith(_FakeCategories.new),
        transactionsControllerProvider.overrideWith(_FakeTransactions.new),
        budgetsControllerProvider.overrideWith(_FakeBudgets.new),
        goalsControllerProvider.overrideWith(_FakeGoals.new),
        investmentControllerProvider.overrideWith(
          () => _FakeInvestments(investments ?? _emptyInvestments),
        ),
        profileProvider.overrideWith(
          (ref) async => const AppUser(userId: 1, username: 'Sajib Orpio', email: 'sajib@example.com'),
        ),
      ],
      child: MaterialApp(theme: dark ? AppTheme.dark : AppTheme.light, debugShowCheckedModeBanner: false, home: screen),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }
}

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
  final icons = _findMaterialIconsFont();
  if (icons != null) {
    final iconLoader = FontLoader('MaterialIcons');
    iconLoader.addFont(
      Future.value(ByteData.sublistView(icons.readAsBytesSync())),
    );
    await iconLoader.load();
  }
}

File? _findMaterialIconsFont() {
  final roots = <Directory>[
    if (Platform.environment['FLUTTER_ROOT'] case final root?)
      Directory(root),
    File(Platform.resolvedExecutable).parent,
  ];
  const relativePaths = [
    'bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    'cache/artifacts/material_fonts/materialicons-regular.otf',
    'artifacts/material_fonts/materialicons-regular.otf',
  ];
  for (final root in roots) {
    var dir = root;
    for (var depth = 0; depth < 10; depth++) {
      for (final relative in relativePaths) {
        final candidate = File(
          [dir.path, ...relative.split('/')].join(Platform.pathSeparator),
        );
        if (candidate.existsSync()) return candidate;
      }
      if (dir.parent.path == dir.path) break;
      dir = dir.parent;
    }
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  testWidgets('preview home', (tester) async {
    await _pump(tester, const HomeScreen());
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/home.png'));
  });

  testWidgets('preview details', (tester) async {
    await _pump(tester, TransactionDetailsScreen(transaction: _transactions[2]));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/details.png'));
  });

  testWidgets('preview transactions', (tester) async {
    await _pump(tester, const TransactionsScreen());
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/transactions.png'));
  });

  testWidgets('preview reports', (tester) async {
    await _pump(tester, const ReportsScreen());
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/reports.png'));
  });

  testWidgets('preview plan', (tester) async {
    await _pump(tester, const BudgetsScreen());
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/plan.png'));
  });

  testWidgets('preview login', (tester) async {
    await _pump(tester, const LoginScreen(), settle: false);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/login.png'));
  });

  testWidgets('preview onboarding', (tester) async {
    await _pump(tester, const OnboardingScreen(), settle: false);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/onboarding.png'));
  });

  testWidgets('preview home narrow', (tester) async {
    await _pump(tester, const HomeScreen(), width: 360);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/home_narrow.png'));
  });

  testWidgets('preview home dark', (tester) async {
    await _pump(tester, const HomeScreen(), dark: true);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/home_dark.png'));
  });

  testWidgets('preview details narrow', (tester) async {
    await _pump(tester, TransactionDetailsScreen(transaction: _transactions[2]), width: 360);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/details_narrow.png'));
  });

  testWidgets('preview details transfer', (tester) async {
    final transfer = _tx(id: 99, categoryId: 9, type: TransactionType.transfer, amount: 250, date: _day(20), description: 'Move to savings', destinationAccountId: 2, payment: PaymentMethod.bankTransfer);
    await _pump(tester, TransactionDetailsScreen(transaction: transfer));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/details_transfer.png'));
  });

  testWidgets('preview transactions dark', (tester) async {
    await _pump(tester, const TransactionsScreen(), dark: true);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/transactions_dark.png'));
  });

  testWidgets('preview investments', (tester) async {
    await _pump(tester, const InvestmentsScreen(), investments: _investments);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/investments.png'));
  });

  testWidgets('preview investments empty', (tester) async {
    await _pump(tester, const InvestmentsScreen());
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/investments_empty.png'));
  });
}
