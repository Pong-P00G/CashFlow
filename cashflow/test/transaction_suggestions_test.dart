import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cashflow/core/utils/transaction_suggestions.dart';
import 'package:cashflow/models/account.dart';
import 'package:cashflow/models/category.dart';
import 'package:cashflow/models/enums.dart';
import 'package:cashflow/models/transaction.dart';
import 'package:cashflow/providers/transaction_defaults.dart';

Category _category(
  int id,
  String name,
  CategoryType type, {
  bool archived = false,
}) {
  return Category(
    categoryId: id,
    categoryName: name,
    categoryType: type,
    color: '#6558F5',
    icon: 'payments',
    isArchived: archived,
  );
}

TransactionModel _tx({
  required int id,
  required int categoryId,
  required TransactionType type,
  required DateTime date,
  String? description,
  String? merchant,
  TransactionStatus status = TransactionStatus.posted,
}) {
  return TransactionModel(
    id: id,
    userId: 1,
    accountId: 1,
    categoryId: categoryId,
    type: type,
    amount: 10,
    currencyCode: 'USD',
    paymentMethod: PaymentMethod.cash,
    transactionDate: date,
    description: description,
    merchantName: merchant,
    status: status,
  );
}

void main() {
  final now = DateTime(2026, 6, 15, 12);

  group('TransactionSuggestions.rankedCategories', () {
    test('ranks by 90-day frequency, recent use, then alphabetically', () {
      final categories = [
        _category(1, 'Groceries', CategoryType.expense),
        _category(2, 'Dining out', CategoryType.expense),
        _category(3, 'Rent', CategoryType.expense),
        _category(4, 'Transport', CategoryType.expense),
        _category(5, 'Entertainment', CategoryType.expense),
        _category(6, 'Archived', CategoryType.expense, archived: true),
        _category(7, 'Bonus', CategoryType.income),
      ];
      final transactions = [
        _tx(
          id: 1,
          categoryId: 1,
          type: TransactionType.expense,
          date: now.subtract(const Duration(days: 30)),
        ),
        _tx(
          id: 2,
          categoryId: 1,
          type: TransactionType.expense,
          date: now.subtract(const Duration(days: 20)),
        ),
        _tx(
          id: 3,
          categoryId: 2,
          type: TransactionType.expense,
          date: now.subtract(const Duration(days: 2)),
        ),
        _tx(
          id: 4,
          categoryId: 3,
          type: TransactionType.expense,
          date: now.subtract(const Duration(days: 5)),
        ),
        _tx(
          id: 5,
          categoryId: 4,
          type: TransactionType.expense,
          date: now.subtract(const Duration(days: 1)),
          status: TransactionStatus.failed,
        ),
        _tx(
          id: 6,
          categoryId: 6,
          type: TransactionType.expense,
          date: now.subtract(const Duration(days: 1)),
        ),
        _tx(
          id: 7,
          categoryId: 7,
          type: TransactionType.income,
          date: now.subtract(const Duration(days: 1)),
        ),
      ];

      final ranked = TransactionSuggestions.rankedCategories(
        categories: categories,
        transactions: transactions,
        type: TransactionType.expense,
        now: now,
      );

      expect(ranked.map((item) => item.categoryName).toList(), [
        'Groceries',
        'Dining out',
        'Rent',
        'Entertainment',
        'Transport',
      ]);
    });

    test('recent-use tie-break still breaks zero-frequency ties', () {
      final categories = [
        _category(1, 'Old favourite', CategoryType.expense),
        _category(2, 'Never used', CategoryType.expense),
        _category(3, 'Recent once', CategoryType.expense),
      ];
      final ranked = TransactionSuggestions.rankedCategories(
        categories: categories,
        transactions: [
          _tx(
            id: 1,
            categoryId: 1,
            type: TransactionType.expense,
            date: now.subtract(const Duration(days: 150)),
          ),
          _tx(
            id: 2,
            categoryId: 3,
            type: TransactionType.expense,
            date: now.subtract(const Duration(days: 10)),
          ),
        ],
        type: TransactionType.expense,
        now: now,
      );

      expect(ranked.map((item) => item.categoryName).toList(), [
        'Recent once',
        'Old favourite',
        'Never used',
      ]);
    });
  });

  group('TransactionSuggestions.descriptionSuggestions', () {
    final transactions = [
      _tx(
        id: 1,
        categoryId: 4,
        type: TransactionType.expense,
        date: now.subtract(const Duration(days: 1)),
        description: 'Blue Bottle Coffee',
        merchant: 'Blue Bottle',
      ),
      _tx(
        id: 2,
        categoryId: 4,
        type: TransactionType.expense,
        date: now.subtract(const Duration(days: 2)),
        description: 'Blue Bottle Coffee',
      ),
      _tx(
        id: 3,
        categoryId: 4,
        type: TransactionType.expense,
        date: now.subtract(const Duration(days: 3)),
        description: 'Whole Foods Market',
        merchant: 'Whole Foods',
      ),
      _tx(
        id: 4,
        categoryId: 4,
        type: TransactionType.expense,
        date: now.subtract(const Duration(days: 4)),
        description: 'Failed purchase',
        status: TransactionStatus.failed,
      ),
      _tx(
        id: 5,
        categoryId: 1,
        type: TransactionType.income,
        date: now.subtract(const Duration(days: 1)),
        description: 'Monthly salary',
      ),
    ];

    test('returns recent unique descriptions and merchants for the type', () {
      final suggestions = TransactionSuggestions.descriptionSuggestions(
        transactions: transactions,
        type: TransactionType.expense,
      );

      expect(suggestions, [
        'Blue Bottle Coffee',
        'Blue Bottle',
        'Whole Foods Market',
      ]);
    });

    test('filters by query and hides exact matches', () {
      expect(
        TransactionSuggestions.descriptionSuggestions(
          transactions: transactions,
          type: TransactionType.expense,
          query: 'whole',
          limit: 5,
        ),
        ['Whole Foods Market', 'Whole Foods'],
      );
      expect(
        TransactionSuggestions.descriptionSuggestions(
          transactions: transactions,
          type: TransactionType.expense,
          query: 'Whole Foods Market',
          limit: 5,
        ),
        isNot(contains('Whole Foods Market')),
      );
    });
  });

  group('TransactionSuggestions.categorySuggestion', () {
    final categories = [
      _category(1, 'Groceries', CategoryType.expense),
      _category(2, 'Dining out', CategoryType.expense),
      _category(3, 'Archived', CategoryType.expense, archived: true),
    ];
    final transactions = [
      _tx(
        id: 1,
        categoryId: 3,
        type: TransactionType.expense,
        date: now.subtract(const Duration(days: 1)),
        description: 'Coffee shop',
      ),
      _tx(
        id: 2,
        categoryId: 2,
        type: TransactionType.expense,
        date: now.subtract(const Duration(days: 3)),
        description: 'Whole Foods Market',
        merchant: 'Whole Foods',
      ),
      _tx(
        id: 3,
        categoryId: 1,
        type: TransactionType.expense,
        date: now.subtract(const Duration(days: 5)),
        description: 'Coffee beans',
      ),
    ];

    test('returns the last active category for a similar description', () {
      expect(
        TransactionSuggestions.categorySuggestion(
          description: 'whole',
          transactions: transactions,
          categories: categories,
          type: TransactionType.expense,
        ),
        2,
      );
      expect(
        TransactionSuggestions.categorySuggestion(
          description: 'Coffee',
          transactions: transactions,
          categories: categories,
          type: TransactionType.expense,
        ),
        1,
      );
    });

    test('ignores short queries, other types and missing active matches', () {
      expect(
        TransactionSuggestions.categorySuggestion(
          description: 'c',
          transactions: transactions,
          categories: categories,
          type: TransactionType.expense,
        ),
        isNull,
      );
      expect(
        TransactionSuggestions.categorySuggestion(
          description: 'Whole Foods',
          transactions: transactions,
          categories: categories,
          type: TransactionType.income,
        ),
        isNull,
      );
      expect(
        TransactionSuggestions.categorySuggestion(
          description: 'Coffee shop',
          transactions: transactions,
          categories: [_category(1, 'Groceries', CategoryType.expense)],
          type: TransactionType.expense,
        ),
        isNull,
      );
    });
  });

  group('TransactionDefaults', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('infers payment methods from account type', () async {
      final prefs = await SharedPreferences.getInstance();
      final defaults = TransactionDefaults(prefs);

      PaymentMethod paymentFor(AccountType type) {
        return defaults.defaultPaymentFor(
          Account(
            accountId: 1,
            accountName: 'Test',
            accountType: type,
            currencyCode: 'USD',
            openingBalance: 0,
          ),
        );
      }

      expect(paymentFor(AccountType.cash), PaymentMethod.cash);
      expect(paymentFor(AccountType.bank), PaymentMethod.bankTransfer);
      expect(paymentFor(AccountType.creditCard), PaymentMethod.creditCard);
      expect(paymentFor(AccountType.wallet), PaymentMethod.mobileMoney);
      expect(paymentFor(AccountType.other), PaymentMethod.other);
    });

    test('remembers last account and per-account payment method', () async {
      final prefs = await SharedPreferences.getInstance();
      final defaults = TransactionDefaults(prefs);

      await defaults.remember(
        accountId: 7,
        paymentMethod: PaymentMethod.debitCard,
      );

      expect(defaults.lastAccountId(), 7);
      expect(defaults.lastPaymentMethod(7), PaymentMethod.debitCard);
      expect(defaults.lastPaymentMethod(8), isNull);
      expect(
        defaults.defaultPaymentFor(
          const Account(
            accountId: 7,
            accountName: 'Bank',
            accountType: AccountType.bank,
            currencyCode: 'USD',
            openingBalance: 0,
          ),
        ),
        PaymentMethod.debitCard,
      );
    });
  });
}
