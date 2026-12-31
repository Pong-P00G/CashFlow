import 'dart:io';

import 'package:cashflow/core/icons/app_icons.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Every custom SVG shipped in `assets/icons/`.
const _iconNames = <String>[
  'account',
  'add',
  'apps',
  'arrowBack',
  'bell',
  'bellOff',
  'bill',
  'bills',
  'calendar',
  'category',
  'check',
  'chevronLeft',
  'chevronRight',
  'clock',
  'close',
  'coffee',
  'crypto',
  'debt',
  'delete',
  'edit',
  'education',
  'empty',
  'entertainment',
  'expense',
  'eye',
  'eyeOff',
  'filter',
  'gift',
  'groceries',
  'health',
  'home',
  'income',
  'investment',
  'language',
  'logout',
  'netWorth',
  'palette',
  'plan',
  'profile',
  'receipt',
  'recurring',
  'reports',
  'restaurant',
  'salary',
  'savings',
  'search',
  'settings',
  'shield',
  'shopping',
  'store',
  'subscription',
  'tag',
  'transactions',
  'transfer',
  'transport',
  'travel',
  'trendDown',
  'trendUp',
  'wallet',
  'warning',
  'work',
];

/// Pure-stroke action marks that intentionally carry no soft fill.
const _strokeOnly = <String>{
  'add',
  'bellOff',
  'check',
  'chevronLeft',
  'chevronRight',
  'close',
  'eyeOff',
  'recurring',
};

const _categoryAssets = <String, String>{
  'restaurant': 'restaurant',
  'groceries': 'groceries',
  'shopping': 'shopping',
  'shopping_cart': 'groceries',
  'transport': 'transport',
  'home': 'home',
  'bills': 'bills',
  'health': 'health',
  'entertainment': 'entertainment',
  'education': 'education',
  'travel': 'travel',
  'salary': 'salary',
  'payments': 'salary',
  'gift': 'gift',
  'savings': 'savings',
  'transfer': 'transfer',
  'coffee': 'coffee',
  'work': 'work',
  'investment': 'investment',
  'crypto': 'crypto',
  'debt': 'debt',
  'subscription': 'subscription',
  'other': 'category',
};

void main() {
  test('assets/icons contains exactly the remodeled icon set', () {
    final files =
        Directory('assets/icons')
            .listSync()
            .whereType<File>()
            .map((file) => file.uri.pathSegments.last)
            .where((name) => name.endsWith('.svg'))
            .map((name) => name.substring(0, name.length - 4))
            .toList()
          ..sort();
    final expected = [..._iconNames]..sort();
    expect(files, expected);
  });

  test('every icon shares the 24px duotone grid and rounded ink strokes', () {
    for (final name in _iconNames) {
      final svg = File('assets/icons/$name.svg').readAsStringSync();
      expect(svg, contains('viewBox="0 0 24 24"'), reason: name);
      expect(svg, contains('stroke="currentColor"'), reason: name);
      expect(svg, contains('stroke-width="1.75"'), reason: name);
      expect(
        svg,
        contains('stroke-linecap="round"'),
        reason: '$name should use round caps',
      );
      expect(
        svg,
        contains('stroke-linejoin="round"'),
        reason: '$name should use round joins',
      );
      if (!_strokeOnly.contains(name)) {
        expect(
          RegExp(r'fill="currentColor"[^>]*fill-opacity').hasMatch(svg),
          isTrue,
          reason: '$name should carry at least one soft duotone fill',
        );
      }
    }
  });

  test('category keys resolve to bundled custom glyphs', () {
    for (final entry in _categoryAssets.entries) {
      final asset = AppIcons.categoryAsset(entry.key);
      expect(asset, entry.value, reason: entry.key);
      expect(
        File('assets/icons/$asset.svg').existsSync(),
        isTrue,
        reason: 'missing asset for ${entry.key}',
      );
    }
    expect(AppIcons.categoryAsset('unknown'), isNull);
    expect(AppIcons.categoryAsset(null), isNull);
    expect(AppIcons.categoryAsset('  Restaurant '), 'restaurant');
  });

  testWidgets('all named icon builders render as SVG widgets', (tester) async {
    final widgets = <Widget>[
      AppIcons.wallet(),
      AppIcons.home(),
      AppIcons.reports(),
      AppIcons.plan(),
      AppIcons.transactions(),
      AppIcons.add(),
      AppIcons.apps(),
      AppIcons.bills(),
      AppIcons.income(),
      AppIcons.expense(),
      AppIcons.savings(),
      AppIcons.transfer(),
      AppIcons.bill(),
      AppIcons.recurring(),
      AppIcons.receipt(),
      AppIcons.trendUp(),
      AppIcons.trendDown(),
      AppIcons.calendar(),
      AppIcons.investment(),
      AppIcons.crypto(),
      AppIcons.debt(),
      AppIcons.subscription(),
      AppIcons.netWorth(),
      AppIcons.category(),
      AppIcons.account(),
      AppIcons.profile(),
      AppIcons.settings(),
      AppIcons.search(),
      AppIcons.filter(),
      AppIcons.empty(),
      AppIcons.tag(),
      AppIcons.store(),
      AppIcons.edit(),
      AppIcons.delete(),
      AppIcons.check(),
      AppIcons.close(),
      AppIcons.chevronLeft(),
      AppIcons.chevronRight(),
      AppIcons.arrowBack(),
      AppIcons.eye(),
      AppIcons.eyeOff(),
      AppIcons.warning(),
      AppIcons.clock(),
      AppIcons.palette(),
      AppIcons.language(),
      AppIcons.bell(),
      AppIcons.bellOff(),
      AppIcons.logout(),
      AppIcons.shield(),
      for (final name in _iconNames) AppIcons.icon(name, size: 24),
      for (final key in _categoryAssets.keys) AppIcons.categoryFor(key),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: Wrap(children: widgets)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(SvgPicture), findsNWidgets(widgets.length));
  });
}
