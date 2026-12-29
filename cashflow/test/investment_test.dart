import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cashflow/core/theme/app_theme.dart';
import 'package:cashflow/features/investment/investments_screen.dart';
import 'package:cashflow/models/investment.dart';
import 'package:cashflow/providers/core_providers.dart';
import 'package:cashflow/providers/investment_providers.dart';
import 'package:cashflow/widgets/primary_button.dart';

final _holdings = <InvestmentModel>[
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

class _FakeInvestments extends InvestmentController {
  @override
  Future<List<InvestmentModel>> build() async => [..._holdings];
}

class _EmptyInvestments extends InvestmentController {
  @override
  Future<List<InvestmentModel>> build() async => const [];
}

Future<void> _pumpScreen(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'currency_code': 'USD'});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        investmentControllerProvider.overrideWith(_FakeInvestments.new),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const InvestmentsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('investment model computes value and gain/loss', () {
    final holding = _holdings.first;
    expect(holding.marketValue, 2000);
    expect(holding.costBasis, 1500);
    expect(holding.gainLoss, 500);
    expect(holding.gainLossPercent, closeTo(1 / 3, 0.0001));

    final roundTrip = InvestmentModel.fromJson(holding.toJson());
    expect(roundTrip, holding);
  });

  test('portfolio providers sum value and gain/loss', () async {
    final container = ProviderContainer(
      overrides: [
        investmentControllerProvider.overrideWith(_FakeInvestments.new),
      ],
    );
    addTearDown(container.dispose);

    await container.read(investmentControllerProvider.future);

    expect(container.read(investmentsProvider), hasLength(2));
    expect(container.read(totalPortfolioValueProvider), 17000);
    expect(container.read(totalGainLossProvider), 5500);
  });

  testWidgets('investments screen lists holdings and totals', (tester) async {
    await _pumpScreen(tester);

    expect(find.text('Investments'), findsOneWidget);
    expect(find.text('AAPL'), findsOneWidget);
    expect(find.text('BTC'), findsOneWidget);
    expect(find.textContaining(r'$17,000.00'), findsOneWidget);
    expect(find.textContaining(r'+$5,500.00'), findsOneWidget);
    expect(find.textContaining(r'+$500.00'), findsOneWidget);
    expect(find.textContaining(r'+$5,000.00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('investments screen renders at compact width', (tester) async {
    await _pumpScreen(tester, size: const Size(320, 640));

    expect(find.text('Holdings'), findsOneWidget);
    expect(find.text('AAPL'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty investments screen shows empty state', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'currency_code': 'USD'});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          investmentControllerProvider.overrideWith(_EmptyInvestments.new),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: const InvestmentsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No investments yet'), findsOneWidget);
    expect(find.text('Start building your portfolio'), findsOneWidget);
  });

  testWidgets('add investment sheet creates a holding', (tester) async {
    await _pumpScreen(tester);

    // Open the add sheet from the app bar action.
    await tester.tap(find.byTooltip('Add investment'));
    await tester.pumpAndSettle();
    expect(find.text('Add investment'), findsWidgets);

    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('investment_ticker')),
        matching: find.byType(TextFormField),
      ),
      'msft',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('investment_name')),
        matching: find.byType(TextFormField),
      ),
      'Microsoft',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('investment_shares')),
        matching: find.byType(TextFormField),
      ),
      '4',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('investment_buy_price')),
        matching: find.byType(TextFormField),
      ),
      '300',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('investment_current_price')),
        matching: find.byType(TextFormField),
      ),
      '350',
    );

    await tester.ensureVisible(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();

    expect(find.text('Investment added'), findsOneWidget);
    expect(find.text('MSFT'), findsOneWidget);
    expect(find.text('Microsoft'), findsOneWidget);
  });
}
