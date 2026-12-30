import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cashflow/core/network/api_client.dart';
import 'package:cashflow/core/network/api_exception.dart';
import 'package:cashflow/core/theme/app_theme.dart';
import 'package:cashflow/features/transactions/add_transaction_sheet.dart';
import 'package:cashflow/features/transactions/widgets/transaction_form.dart';
import 'package:cashflow/models/account.dart';
import 'package:cashflow/models/category.dart';
import 'package:cashflow/models/enums.dart';
import 'package:cashflow/models/transaction.dart';
import 'package:cashflow/models/workspace.dart';
import 'package:cashflow/providers/core_providers.dart';
import 'package:cashflow/providers/finance_providers.dart';
import 'package:cashflow/providers/workspace_providers.dart';
import 'package:cashflow/services/tag_service.dart';
import 'package:cashflow/services/workspace_service.dart';

const _accountsFixture = <Account>[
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
    currencyCode: 'KHR',
    openingBalance: 0,
    color: '#FF6B4A',
  ),
];

const _categoriesFixture = <Category>[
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
  Category(
    categoryId: 9,
    categoryName: 'Transfer',
    categoryType: CategoryType.transfer,
    color: '#6558F5',
    icon: 'swap_horiz',
  ),
];

class _Accounts extends AccountsController {
  _Accounts(this.items);

  final List<Account> items;

  @override
  Future<List<Account>> build() async => items;
}

class _Categories extends CategoriesController {
  _Categories(this.items);

  final List<Category> items;

  @override
  Future<List<Category>> build() async => items;
}

class _Workspace extends WorkspaceController {
  _Workspace(this.data);

  final WorkspaceData data;

  @override
  Future<WorkspaceData> build() async => data;
}

class _Harness {
  int failNextCreates = 0;
  int nextId = 100;
  final createdInputs = <TransactionInput>[];
  final updates = <(int, TransactionInput)>[];
  final deletedIds = <int>[];
}

class _Transactions extends TransactionsController {
  _Transactions(this.harness, this.initial);

  final _Harness harness;
  final List<TransactionModel> initial;

  @override
  Future<List<TransactionModel>> build() async => initial;

  TransactionModel _model(int id, TransactionInput input, {int userId = 1}) {
    return TransactionModel(
      id: id,
      userId: userId,
      accountId: input.accountId,
      categoryId: input.categoryId,
      destinationAccountId: input.destinationAccountId,
      type: input.type,
      amount: input.amount,
      currencyCode: input.currencyCode,
      paymentMethod: input.paymentMethod,
      transactionDate: input.transactionDate,
      description: input.description,
      merchantName: input.merchantName,
      status: input.status,
      note: input.note,
      locationName: input.locationName,
    );
  }

  @override
  Future<TransactionModel> create(TransactionInput input) async {
    harness.createdInputs.add(input);
    if (harness.failNextCreates > 0) {
      harness.failNextCreates--;
      throw const ApiException(
        'Server is unavailable.',
        type: ApiErrorType.server,
      );
    }
    final created = _model(harness.nextId++, input);
    state = AsyncData([
      ...(state.value ?? const <TransactionModel>[]),
      created,
    ]);
    return created;
  }

  @override
  Future<TransactionModel> updateTransaction(
    int id,
    TransactionInput input,
  ) async {
    harness.updates.add((id, input));
    final current = state.value ?? const <TransactionModel>[];
    TransactionModel? previous;
    for (final item in current) {
      if (item.id == id) {
        previous = item;
        break;
      }
    }
    final updated = _model(id, input, userId: previous?.userId ?? 1);
    state = AsyncData([
      for (final item in current)
        if (item.id == id) updated else item,
    ]);
    return updated;
  }

  @override
  Future<void> delete(int id) async {
    harness.deletedIds.add(id);
    final current = state.value ?? const <TransactionModel>[];
    state = AsyncData(current.where((item) => item.id != id).toList());
  }
}

class _FakeTagService extends TagService {
  _FakeTagService() : super(ApiClient(Dio()));

  final createdNames = <String>[];
  final linked = <(int, int)>[];
  final unlinked = <int>[];
  int nextTagId = 50;
  int nextLinkId = 500;

  @override
  Future<TagRecord> create(String name, {String? color}) async {
    createdNames.add(name);
    return TagRecord(tagId: nextTagId++, tagName: name, color: color);
  }

  @override
  Future<TransactionTagRecord> link({
    required int transactionId,
    required int tagId,
  }) async {
    linked.add((transactionId, tagId));
    return TransactionTagRecord(
      transactionTagId: nextLinkId++,
      transactionId: transactionId,
      tagId: tagId,
    );
  }

  @override
  Future<void> unlink(int transactionTagId) async {
    unlinked.add(transactionTagId);
  }
}

Future<_Harness> _pump(
  WidgetTester tester,
  Widget Function() buildChild, {
  Size size = const Size(390, 844),
  Map<String, Object> prefs = const {},
  List<Account> accounts = _accountsFixture,
  List<Category> categories = _categoriesFixture,
  List<TransactionModel> transactions = const [],
  WorkspaceData workspace = const WorkspaceData(),
  _FakeTagService? tagService,
  _Harness? harness,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final prefsInstance = await SharedPreferences.getInstance();
  final h = harness ?? _Harness();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefsInstance),
        firebaseInitializedProvider.overrideWithValue(true),
        accountsControllerProvider.overrideWith(() => _Accounts(accounts)),
        categoriesControllerProvider.overrideWith(
          () => _Categories(categories),
        ),
        transactionsControllerProvider.overrideWith(
          () => _Transactions(h, transactions),
        ),
        workspaceControllerProvider.overrideWith(() => _Workspace(workspace)),
        tagServiceProvider.overrideWithValue(tagService ?? _FakeTagService()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: buildChild(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  return h;
}

Widget _formHost({TransactionForm form = const TransactionForm()}) {
  return Scaffold(body: form);
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(
    finder.evaluate().single,
    alignment: 0.4,
    duration: Duration.zero,
  );
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _settleSnackBars(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 7));
  await tester.pumpAndSettle();
}

String _fieldText(WidgetTester tester, Key key) {
  final field = tester.widget<TextField>(
    find.descendant(of: find.byKey(key), matching: find.byType(TextField)),
  );
  return field.controller?.text ?? '';
}

void main() {
  testWidgets(
    'prefills the remembered account, payment method and account currency',
    (tester) async {
      final khrAccounts = [
        _accountsFixture[0],
        const Account(
          accountId: 2,
          accountName: 'Riel Wallet',
          accountType: AccountType.wallet,
          currencyCode: 'KHR',
          openingBalance: 100000,
          color: '#15B77E',
        ),
      ];
      await _pump(
        tester,
        () => _formHost(),
        accounts: khrAccounts,
        prefs: {
          'transaction_last_account_id': 2,
          'transaction_payment_method_2': 'mobile_money',
        },
      );

      expect(find.text('Riel Wallet'), findsOneWidget);
      expect(find.text('KHR'), findsWidgets);
      expect(find.textContaining('Mobile money'), findsOneWidget);

      final amountField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('transaction-amount-field')),
          matching: find.byType(TextField),
        ),
      );
      expect(amountField.decoration?.prefixText, contains('៛'));
    },
  );

  testWidgets('auto-selects a single account and infers its payment method', (
    tester,
  ) async {
    await _pump(tester, () => _formHost(), accounts: [_accountsFixture[0]]);

    expect(find.text('Everyday Checking'), findsOneWidget);
    expect(find.textContaining('Bank transfer'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Save & add another'), findsOneWidget);
  });

  testWidgets(
    'adds an expense with the selected category and remembered account',
    (tester) async {
      final h = await _pump(
        tester,
        () => _formHost(),
        prefs: {'transaction_last_account_id': 1},
      );

      await tester.enterText(
        find.byKey(const Key('transaction-amount-field')),
        '42.5',
      );
      await tester.enterText(
        find.byKey(const Key('transaction-description-field')),
        'Lunch',
      );
      await _tapVisible(tester, find.byKey(const ValueKey('category-tile-5')));
      await tester.tap(find.byKey(const Key('save-transaction-button')));
      await tester.pumpAndSettle();

      expect(h.createdInputs, hasLength(1));
      final input = h.createdInputs.single;
      expect(input.type, TransactionType.expense);
      expect(input.accountId, 1);
      expect(input.categoryId, 5);
      expect(input.amount, 42.5);
      expect(input.currencyCode, 'USD');
      expect(input.paymentMethod, PaymentMethod.bankTransfer);
      expect(input.description, 'Lunch');
      expect(input.status, TransactionStatus.posted);
      expect(find.text('Transaction added'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
      await _settleSnackBars(tester);
    },
  );

  testWidgets('requires an explicit account when several are available', (
    tester,
  ) async {
    final h = await _pump(tester, () => _formHost());

    await tester.enterText(
      find.byKey(const Key('transaction-amount-field')),
      '10',
    );
    await _tapVisible(tester, find.byKey(const ValueKey('category-tile-4')));
    await tester.tap(find.byKey(const Key('save-transaction-button')));
    await tester.pumpAndSettle();

    expect(find.text('Choose an account.'), findsOneWidget);
    expect(h.createdInputs, isEmpty);
  });

  testWidgets('preserves input on API error and retries with the same values', (
    tester,
  ) async {
    final h = _Harness()..failNextCreates = 1;
    await _pump(
      tester,
      () => _formHost(form: const TransactionForm(initialAccountId: 1)),
      harness: h,
    );

    await tester.enterText(
      find.byKey(const Key('transaction-amount-field')),
      '25',
    );
    await tester.enterText(
      find.byKey(const Key('transaction-description-field')),
      'Taxi',
    );
    await _tapVisible(tester, find.byKey(const ValueKey('category-tile-6')));
    await tester.tap(find.byKey(const Key('save-transaction-button')));
    await tester.pumpAndSettle();

    expect(find.text('Server is unavailable.'), findsOneWidget);
    expect(_fieldText(tester, const Key('transaction-amount-field')), '25');
    expect(
      _fieldText(tester, const Key('transaction-description-field')),
      'Taxi',
    );

    await tester.tap(find.byKey(const Key('save-transaction-button')));
    await tester.pumpAndSettle();

    expect(h.createdInputs, hasLength(2));
    expect(h.createdInputs.last.amount, 25);
    expect(h.createdInputs.last.description, 'Taxi');
    expect(h.createdInputs.last.categoryId, 6);
    expect(find.text('Transaction added'), findsOneWidget);
    await _settleSnackBars(tester);
  });

  testWidgets('save and add another resets the draft and Undo deletes it', (
    tester,
  ) async {
    final h = await _pump(
      tester,
      () => _formHost(),
      prefs: {'transaction_last_account_id': 1},
    );

    await tester.enterText(
      find.byKey(const Key('transaction-amount-field')),
      '12',
    );
    await tester.enterText(
      find.byKey(const Key('transaction-description-field')),
      'Coffee',
    );
    await _tapVisible(tester, find.byKey(const ValueKey('category-tile-5')));
    await _tapVisible(tester, find.byKey(const Key('save-another-button')));

    expect(h.createdInputs, hasLength(1));
    expect(_fieldText(tester, const Key('transaction-amount-field')), '');
    expect(_fieldText(tester, const Key('transaction-description-field')), '');
    expect(find.text('Transaction added'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(h.deletedIds, [100]);
    expect(find.text('Transaction undone'), findsOneWidget);
    await _settleSnackBars(tester);

    // Account is kept but category is reset for the next entry.
    await tester.enterText(
      find.byKey(const Key('transaction-amount-field')),
      '5',
    );
    await tester.tap(find.byKey(const Key('save-transaction-button')));
    await tester.pumpAndSettle();
    expect(find.text('Choose a category.'), findsOneWidget);
    expect(h.createdInputs, hasLength(1));
  });

  testWidgets(
    'quick-add sheet saves, closes, and keeps the root Undo snackbar',
    (tester) async {
      final h = await _pump(
        tester,
        () => Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => showAddTransactionSheet(
                  context,
                  type: TransactionType.income,
                ),
                child: const Text('Open quick add'),
              ),
            ),
          ),
        ),
        prefs: {'transaction_last_account_id': 1},
      );

      await tester.tap(find.text('Open quick add'));
      await tester.pumpAndSettle();
      expect(find.text('Add transaction'), findsOneWidget);
      expect(find.byKey(const ValueKey('category-tile-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('category-tile-4')), findsNothing);

      await tester.enterText(
        find.byKey(const Key('transaction-amount-field')),
        '100',
      );
      await _tapVisible(tester, find.byKey(const ValueKey('category-tile-1')));
      await tester.tap(find.byKey(const Key('save-transaction-button')));
      await tester.pumpAndSettle();

      expect(find.text('Add transaction'), findsNothing);
      expect(h.createdInputs.single.type, TransactionType.income);
      expect(h.createdInputs.single.categoryId, 1);
      expect(find.text('Transaction added'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(h.deletedIds, [100]);
      expect(find.text('Transaction undone'), findsOneWidget);
      await _settleSnackBars(tester);
    },
  );

  testWidgets('presets account, category and date through form entry points', (
    tester,
  ) async {
    final h = await _pump(
      tester,
      () => _formHost(
        form: TransactionForm(
          initialType: TransactionType.expense,
          initialAccountId: 2,
          initialCategoryId: 5,
          initialDate: DateTime(2024, 3, 15),
        ),
      ),
    );

    expect(find.text('Cash Wallet'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('transaction-amount-field')),
      '18',
    );
    await tester.tap(find.byKey(const Key('save-transaction-button')));
    await tester.pumpAndSettle();

    expect(h.createdInputs, hasLength(1));
    final input = h.createdInputs.single;
    expect(input.accountId, 2);
    expect(input.categoryId, 5);
    expect(input.transactionDate.year, 2024);
    expect(input.transactionDate.month, 3);
    expect(input.transactionDate.day, 15);
    expect(find.text('Mar 15, 2024'), findsOneWidget);
    await _settleSnackBars(tester);
  });

  testWidgets('quick-add sheet guards dirty dismissal with a confirmation', (
    tester,
  ) async {
    final h = await _pump(
      tester,
      () => Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showAddTransactionSheet(context),
              child: const Text('Open quick add'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open quick add'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('transaction-amount-field')),
      '10',
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    expect(find.text('Discard this transaction?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Add transaction'), findsOneWidget);
    expect(_fieldText(tester, const Key('transaction-amount-field')), '10');

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    expect(find.text('Add transaction'), findsNothing);
    expect(h.createdInputs, isEmpty);
  });

  testWidgets('edit prefills the transaction, expands details and syncs tags', (
    tester,
  ) async {
    final existing = TransactionModel(
      id: 7,
      userId: 1,
      accountId: 3,
      categoryId: 5,
      type: TransactionType.expense,
      amount: 38.5,
      currencyCode: 'KHR',
      paymentMethod: PaymentMethod.creditCard,
      transactionDate: DateTime(2026, 5, 1),
      description: 'Latte',
      merchantName: 'Blue Bottle',
      note: 'Morning',
    );
    final workspace = WorkspaceData(
      tags: const [
        TagRecord(tagId: 1, tagName: 'Work'),
        TagRecord(tagId: 2, tagName: 'Trip'),
      ],
      transactionTags: const [
        TransactionTagRecord(transactionTagId: 11, transactionId: 7, tagId: 1),
      ],
    );
    final harness = _Harness();
    final tagService = _FakeTagService();
    await _pump(
      tester,
      () => _formHost(form: TransactionForm(existing: existing)),
      harness: harness,
      workspace: workspace,
      tagService: tagService,
    );

    expect(_fieldText(tester, const Key('transaction-amount-field')), '38.5');
    expect(
      _fieldText(tester, const Key('transaction-description-field')),
      'Latte',
    );
    expect(find.text('Save changes'), findsOneWidget);
    expect(find.byKey(const Key('save-another-button')), findsNothing);
    expect(find.byKey(const Key('transaction-merchant-field')), findsOneWidget);
    expect(find.byKey(const Key('transaction-note-field')), findsOneWidget);

    final workChip = tester.widget<FilterChip>(
      find.byKey(const ValueKey('tag-chip-1')),
    );
    expect(workChip.selected, isTrue);
    final tripChip = tester.widget<FilterChip>(
      find.byKey(const ValueKey('tag-chip-2')),
    );
    expect(tripChip.selected, isFalse);

    await _tapVisible(tester, find.byKey(const ValueKey('tag-chip-1')));
    await tester.tap(find.byKey(const Key('save-transaction-button')));
    await tester.pumpAndSettle();

    expect(harness.updates, hasLength(1));
    final (id, input) = harness.updates.single;
    expect(id, 7);
    expect(input.accountId, 3);
    expect(input.categoryId, 5);
    expect(input.amount, 38.5);
    expect(input.description, 'Latte');
    expect(input.merchantName, 'Blue Bottle');
    expect(input.note, 'Morning');
    expect(input.paymentMethod, PaymentMethod.creditCard);
    expect(tagService.unlinked, [11]);
    expect(find.text('Transaction updated'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    await _settleSnackBars(tester);
  });

  testWidgets(
    'edit expands details when payment differs from account default',
    (tester) async {
      final existing = TransactionModel(
        id: 8,
        userId: 1,
        accountId: 1,
        categoryId: 4,
        type: TransactionType.expense,
        amount: 20,
        currencyCode: 'USD',
        paymentMethod: PaymentMethod.cash,
        transactionDate: DateTime(2026, 5, 2),
      );
      await _pump(
        tester,
        () => _formHost(form: TransactionForm(existing: existing)),
      );

      expect(
        find.byKey(const Key('transaction-merchant-field')),
        findsOneWidget,
      );
      expect(find.text('Save changes'), findsOneWidget);
    },
  );

  testWidgets('description and category suggestions apply with one tap', (
    tester,
  ) async {
    final now = DateTime.now();
    final transactions = [
      TransactionModel(
        id: 1,
        userId: 1,
        accountId: 1,
        categoryId: 4,
        type: TransactionType.expense,
        amount: 142,
        currencyCode: 'USD',
        paymentMethod: PaymentMethod.debitCard,
        transactionDate: now.subtract(const Duration(days: 1)),
        description: 'Whole Foods Market',
        merchantName: 'Whole Foods',
      ),
      TransactionModel(
        id: 2,
        userId: 1,
        accountId: 1,
        categoryId: 5,
        type: TransactionType.expense,
        amount: 38,
        currencyCode: 'USD',
        paymentMethod: PaymentMethod.creditCard,
        transactionDate: now.subtract(const Duration(days: 2)),
        description: 'Blue Bottle Coffee',
        merchantName: 'Blue Bottle',
      ),
    ];
    final h = await _pump(
      tester,
      () => _formHost(form: const TransactionForm(initialAccountId: 1)),
      transactions: transactions,
    );

    await tester.enterText(
      find.byKey(const Key('transaction-description-field')),
      'whole',
    );
    await tester.pumpAndSettle();
    final suggestion = find.byKey(
      const ValueKey('description-suggestion-Whole Foods Market'),
    );
    expect(suggestion, findsOneWidget);
    await _tapVisible(tester, suggestion);

    expect(
      _fieldText(tester, const Key('transaction-description-field')),
      'Whole Foods Market',
    );
    expect(find.text('Suggested: Groceries'), findsOneWidget);
    await _tapVisible(tester, find.byKey(const Key('use-suggested-category')));

    await tester.enterText(
      find.byKey(const Key('transaction-amount-field')),
      '20',
    );
    await tester.tap(find.byKey(const Key('save-transaction-button')));
    await tester.pumpAndSettle();

    expect(h.createdInputs.single.categoryId, 4);
    expect(h.createdInputs.single.description, 'Whole Foods Market');
    await _settleSnackBars(tester);
  });

  testWidgets('transfer mode hides payment method and saves a destination', (
    tester,
  ) async {
    final h = await _pump(
      tester,
      () => _formHost(
        form: const TransactionForm(
          initialType: TransactionType.transfer,
          initialAccountId: 1,
        ),
      ),
    );

    expect(find.text('Save transfer'), findsOneWidget);
    expect(find.text('From account'), findsOneWidget);
    expect(find.text('To account'), findsOneWidget);

    await tester.tap(find.byKey(const Key('destination-account-selector')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('account-option-1')), findsNothing);
    expect(find.byKey(const ValueKey('account-option-2')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('account-option-2')));
    await tester.pumpAndSettle();

    await _tapVisible(tester, find.byKey(const Key('more-details-toggle')));
    expect(find.text('Payment method'), findsNothing);
    expect(find.byKey(const Key('transaction-merchant-field')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('transaction-amount-field')),
      '50',
    );
    await _tapVisible(tester, find.byKey(const ValueKey('category-tile-9')));
    await tester.tap(find.byKey(const Key('save-transaction-button')));
    await tester.pumpAndSettle();

    final input = h.createdInputs.single;
    expect(input.type, TransactionType.transfer);
    expect(input.accountId, 1);
    expect(input.destinationAccountId, 2);
    expect(input.categoryId, 9);
    expect(input.amount, 50);
    await _settleSnackBars(tester);
  });

  testWidgets(
    'account and category pickers show balances, search and create actions',
    (tester) async {
      final h = await _pump(
        tester,
        () => _formHost(),
        prefs: {'transaction_last_account_id': 1},
      );

      await _tapVisible(tester, find.byKey(const Key('account-selector')));
      expect(find.text('Choose account'), findsOneWidget);
      expect(find.text('Everyday Checking'), findsWidgets);
      expect(find.text('\$4,250.00'), findsOneWidget);
      expect(find.text('New account'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      await _tapVisible(tester, find.byKey(const Key('all-categories-tile')));
      expect(find.text('Choose category'), findsOneWidget);
      expect(find.text('New category'), findsOneWidget);
      final searchField = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Search categories',
      );
      await tester.enterText(searchField, 'rent');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('category-option-3')), findsOneWidget);
      expect(find.byKey(const ValueKey('category-option-4')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('category-option-3')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('transaction-amount-field')),
        '900',
      );
      await tester.tap(find.byKey(const Key('save-transaction-button')));
      await tester.pumpAndSettle();
      expect(h.createdInputs.single.categoryId, 3);
      await _settleSnackBars(tester);
    },
  );

  testWidgets('creates and links a new tag with a new transaction', (
    tester,
  ) async {
    final tagService = _FakeTagService();
    final h = await _pump(
      tester,
      () => _formHost(form: const TransactionForm(initialAccountId: 1)),
      tagService: tagService,
    );

    await _tapVisible(tester, find.byKey(const Key('more-details-toggle')));
    await _tapVisible(tester, find.byKey(const Key('new-tag-field')));
    await tester.enterText(find.byKey(const Key('new-tag-field')), 'Trip');
    await tester.tap(find.byKey(const Key('add-tag-button')));
    await tester.pumpAndSettle();

    expect(tagService.createdNames, ['Trip']);
    final chip = tester.widget<FilterChip>(
      find.byKey(const ValueKey('tag-chip-50')),
    );
    expect(chip.selected, isTrue);

    await tester.enterText(
      find.byKey(const Key('transaction-amount-field')),
      '10',
    );
    await _tapVisible(tester, find.byKey(const ValueKey('category-tile-4')));
    await tester.tap(find.byKey(const Key('save-transaction-button')));
    await tester.pumpAndSettle();

    expect(tagService.linked, [(100, 50)]);
    expect(h.createdInputs, hasLength(1));
    await _settleSnackBars(tester);
  });

  testWidgets('compact quick-add sheet fits with keyboard insets', (
    tester,
  ) async {
    await _pump(
      tester,
      () => Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showAddTransactionSheet(context),
              child: const Text('Open quick add'),
            ),
          ),
        ),
      ),
      size: const Size(320, 640),
      prefs: {'transaction_last_account_id': 1},
    );

    await tester.tap(find.text('Open quick add'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final saveRect = tester.getRect(
      find.byKey(const Key('save-transaction-button')),
    );
    expect(saveRect.bottom, lessThanOrEqualTo(360));
    expect(saveRect.top, greaterThanOrEqualTo(0));
    expect(find.byKey(const Key('save-another-button')), findsOneWidget);
  });

  testWidgets('edit Undo restores tag links and local workspace state', (
    tester,
  ) async {
    final existing = TransactionModel(
      id: 7,
      userId: 1,
      accountId: 1,
      categoryId: 4,
      type: TransactionType.expense,
      amount: 20,
      currencyCode: 'USD',
      paymentMethod: PaymentMethod.bankTransfer,
      transactionDate: DateTime(2026, 5, 1),
      description: 'Lunch',
    );
    final workspace = WorkspaceData(
      tags: const [TagRecord(tagId: 1, tagName: 'Work')],
      transactionTags: const [
        TransactionTagRecord(transactionTagId: 11, transactionId: 7, tagId: 1),
      ],
    );
    final tagService = _FakeTagService();
    await _pump(
      tester,
      () => _formHost(form: TransactionForm(existing: existing)),
      workspace: workspace,
      tagService: tagService,
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
      listen: false,
    );

    await _tapVisible(tester, find.byKey(const ValueKey('tag-chip-1')));
    await tester.tap(find.byKey(const Key('save-transaction-button')));
    await tester.pumpAndSettle();

    expect(tagService.unlinked, [11]);
    expect(
      container.read(workspaceControllerProvider).value?.transactionTags,
      isEmpty,
    );

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(tagService.linked, [(7, 1)]);
    expect(find.text('Change undone'), findsOneWidget);
    final links = container
        .read(workspaceControllerProvider)
        .value
        ?.transactionTags;
    expect(links, hasLength(1));
    expect(links!.single.transactionId, 7);
    expect(links.single.tagId, 1);
    await _settleSnackBars(tester);
  });

  testWidgets('empty category state offers inline creation', (tester) async {
    await _pump(
      tester,
      () => _formHost(),
      categories: _categoriesFixture
          .where((item) => item.categoryType == CategoryType.income)
          .toList(),
    );

    expect(find.text('No expense categories yet'), findsOneWidget);
    expect(find.byKey(const Key('create-category-button')), findsOneWidget);
  });
}
