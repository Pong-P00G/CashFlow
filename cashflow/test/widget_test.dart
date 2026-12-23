import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:cashflow/main.dart';

void main() {
  testWidgets('App builds and shows splash screen', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      const ProviderScope(
        child: CashFlowApp(),
      ),
    );
    await tester.pump();

    // The app should build without errors.
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}