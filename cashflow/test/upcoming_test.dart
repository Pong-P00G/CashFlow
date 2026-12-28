import 'package:cashflow/core/config/app_config.dart';
import 'package:cashflow/core/theme/app_theme.dart';
import 'package:cashflow/features/plan/upcoming_screen.dart';
import 'package:cashflow/features/settings/currency_screen.dart';
import 'package:cashflow/features/settings/theme_currency_screen.dart';
import 'package:cashflow/models/upcoming.dart';
import 'package:cashflow/models/workspace.dart';
import 'package:cashflow/providers/core_providers.dart';
import 'package:cashflow/providers/settings_providers.dart';
import 'package:cashflow/providers/upcoming_providers.dart';
import 'package:cashflow/widgets/app_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

DateTime _day(int offset) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + offset);
}

BillRecord _bill(
  int id, {
  required int dueOffset,
  String name = 'Bill',
  double amount = 50,
  int reminderDays = 3,
  String status = 'active',
  String frequency = 'monthly',
}) {
  return BillRecord(
    billId: id,
    name: name,
    expectedAmount: amount,
    currencyCode: 'USD',
    accountId: 1,
    frequency: frequency,
    nextDueDate: _day(dueOffset),
    status: status,
    reminderDaysBefore: reminderDays,
  );
}

RecurringTransactionRecord _recurring(int id, {String? description}) {
  return RecurringTransactionRecord(
    recurringTransactionId: id,
    categoryId: 1,
    accountId: 1,
    transactionType: 'expense',
    amount: 1200,
    currencyCode: 'USD',
    frequency: 'monthly',
    nextRunDate: _day(5),
    startDate: _day(-25),
    description: description,
  );
}

class _FakeBills extends BillsController {
  _FakeBills(this._bills);

  final List<BillRecord> _bills;
  int? skippedId;

  @override
  Future<List<BillRecord>> build() async => _bills;

  @override
  Future<void> skip(BillRecord bill) async {
    skippedId = bill.billId;
  }
}

class _FakeRecurring extends RecurringController {
  _FakeRecurring(this._rules);

  final List<RecurringTransactionRecord> _rules;
  int? skippedId;

  @override
  Future<List<RecurringTransactionRecord>> build() async => _rules;

  @override
  Future<void> skip(RecurringTransactionRecord rule) async {
    skippedId = rule.recurringTransactionId;
  }
}

Future<SharedPreferences> _prefs([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

Widget _app(SharedPreferences prefs, Widget home) {
  return ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: home,
    ),
  );
}

Widget _upcomingApp(
  SharedPreferences prefs,
  _FakeBills bills,
  _FakeRecurring recurring,
) {
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      billsControllerProvider.overrideWith(() => bills),
      recurringControllerProvider.overrideWith(() => recurring),
    ],
    child: const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: UpcomingScreen(),
    ),
  );
}

void main() {
  group('Upcoming date math', () {
    test('bill frequencies clamp to the end of shorter months', () {
      expect(
        BillFrequency.monthly.advance(DateTime(2025, 1, 31)),
        DateTime(2025, 2, 28),
      );
      expect(
        BillFrequency.yearly.advance(DateTime(2024, 2, 29)),
        DateTime(2025, 2, 28),
      );
      expect(
        BillFrequency.weekly.advance(DateTime(2025, 1, 28)),
        DateTime(2025, 2, 4),
      );
      expect(
        BillFrequency.once.advance(DateTime(2025, 3, 10)),
        DateTime(2025, 3, 10),
      );
    });

    test('recurring frequencies advance by interval', () {
      expect(
        RecurringFrequency.daily.advance(DateTime(2025, 1, 30), interval: 3),
        DateTime(2025, 2, 2),
      );
      expect(
        RecurringFrequency.monthly.advance(DateTime(2025, 1, 31)),
        DateTime(2025, 2, 28),
      );
      expect(
        RecurringFrequency.yearly.advance(DateTime(2024, 2, 29), interval: 2),
        DateTime(2026, 2, 28),
      );
    });
  });

  group('dueRemindersProvider', () {
    test('returns active bills inside their reminder window, overdue first', () async {
      final prefs = await _prefs();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          billsControllerProvider.overrideWith(
            () => _FakeBills([
              _bill(1, dueOffset: 0),
              _bill(2, dueOffset: 2),
              _bill(3, dueOffset: 4),
              _bill(4, dueOffset: -2),
              _bill(5, dueOffset: 0, status: 'paused'),
              _bill(6, dueOffset: 0, status: 'completed'),
              _bill(7, dueOffset: 1, reminderDays: 0),
            ]),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(billsControllerProvider.future);

      final reminders = container.read(dueRemindersProvider);
      expect(reminders.map((bill) => bill.billId).toList(), [4, 1, 2]);
    });

    test('is empty when notifications are turned off', () async {
      final prefs = await _prefs({AppConfig.notificationsKey: false});
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          billsControllerProvider.overrideWith(
            () => _FakeBills([_bill(1, dueOffset: 0)]),
          ),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(dueRemindersProvider), isEmpty);
    });
  });

  group('Settings preferences', () {
    test('system theme and reduce motion persist locally', () async {
      final prefs = await _prefs({AppConfig.themeKey: 'system'});
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(
        container.read(settingsControllerProvider).themeMode,
        ThemeMode.system,
      );

      await container
          .read(settingsControllerProvider.notifier)
          .setThemeMode(ThemeMode.dark);
      expect(prefs.getString(AppConfig.themeKey), 'dark');

      await container
          .read(settingsControllerProvider.notifier)
          .setThemeMode(ThemeMode.system);
      expect(prefs.getString(AppConfig.themeKey), 'system');
      expect(
        container.read(settingsControllerProvider).themeMode,
        ThemeMode.system,
      );

      await container
          .read(settingsControllerProvider.notifier)
          .setReduceMotion(true);
      expect(prefs.getBool(AppConfig.reduceMotionKey), isTrue);
      expect(container.read(settingsControllerProvider).reduceMotion, isTrue);
    });

    testWidgets('theme screen selects system and toggles reduce motion', (
      tester,
    ) async {
      final prefs = await _prefs();
      await tester.pumpWidget(
        _app(prefs, const ThemeCurrencyScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('System'), findsOneWidget);

      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();
      expect(prefs.getString(AppConfig.themeKey), 'system');

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(prefs.getBool(AppConfig.reduceMotionKey), isTrue);
    });

    testWidgets('currency screen saves the selected currency', (tester) async {
      final prefs = await _prefs();
      await tester.pumpWidget(_app(prefs, const CurrencyScreen()));
      await tester.pumpAndSettle();

      expect(find.text('US Dollar'), findsOneWidget);
      await tester.tap(find.text('Cambodian Riel'));
      await tester.pumpAndSettle();
      expect(prefs.getString(AppConfig.currencyKey), 'KHR');
    });
  });

  group('Upcoming screen', () {
    testWidgets('renders bills and recurring rules at compact width', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final prefs = await _prefs();
      final bills = _FakeBills([
        _bill(1, dueOffset: 1, name: 'Electricity', amount: 92.5),
        _bill(2, dueOffset: -3, name: 'Internet', amount: 45),
      ]);
      final recurring = _FakeRecurring([
        _recurring(10, description: 'Monthly rent'),
      ]);
      await tester.pumpWidget(_upcomingApp(prefs, bills, recurring));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Upcoming & Recurring'), findsOneWidget);
      expect(find.text('Electricity'), findsOneWidget);
      expect(find.text('Internet'), findsOneWidget);
      expect(find.text('Mark paid'), findsNWidgets(2));
      await tester.scrollUntilVisible(
        find.text('Monthly rent'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Monthly rent'), findsOneWidget);
      expect(find.text('Post now'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('skips a bill after confirmation', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final prefs = await _prefs();
      final bills = _FakeBills([
        _bill(1, dueOffset: 2, name: 'Electricity'),
      ]);
      final recurring = _FakeRecurring(const []);
      await tester.pumpWidget(_upcomingApp(prefs, bills, recurring));
      await tester.pumpAndSettle();

      final billCard = find.ancestor(
        of: find.text('Electricity'),
        matching: find.byType(AppCard),
      );
      await tester.tap(
        find.descendant(of: billCard, matching: find.text('Skip')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Skip this cycle?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Skip'));
      await tester.pumpAndSettle();

      expect(bills.skippedId, 1);
      expect(find.text('Skipped Electricity'), findsOneWidget);
    });

    testWidgets('skips a recurring rule after confirmation', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final prefs = await _prefs();
      final bills = _FakeBills(const []);
      final recurring = _FakeRecurring([
        _recurring(10, description: 'Monthly rent'),
      ]);
      await tester.pumpWidget(_upcomingApp(prefs, bills, recurring));
      await tester.pumpAndSettle();

      final ruleCard = find.ancestor(
        of: find.text('Monthly rent'),
        matching: find.byType(AppCard),
      );
      await tester.tap(
        find.descendant(of: ruleCard, matching: find.text('Skip')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Skip next occurrence?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Skip'));
      await tester.pumpAndSettle();

      expect(recurring.skippedId, 10);
      expect(find.text('Skipped next occurrence'), findsOneWidget);
    });
  });
}
