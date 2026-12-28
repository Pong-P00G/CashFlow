import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cashflow/main.dart';
import 'package:cashflow/providers/core_providers.dart';

void main() {
  testWidgets('App builds and shows splash screen', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    // Build our app and trigger a frame.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const CashFlowApp(),
      ),
    );
    await tester.pump();
    // Drain the splash screen's entrance animation timers before the test ends.
    await tester.pump(const Duration(seconds: 1));

    // The app should build without errors.
    expect(find.byType(MaterialApp), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
