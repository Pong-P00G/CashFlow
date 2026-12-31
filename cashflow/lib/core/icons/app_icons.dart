import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Central icon library for CashFlow.
///
/// All custom icons live in `assets/icons/*.svg` on a shared 24×24 grid with
/// rounded caps, a 1.75 px `currentColor` stroke and soft duotone fills at low
/// opacity so the same glyph reads as a warm, inked mark on paper and on dark
/// charcoal. Widgets reference semantic names (e.g. [AppIcons.wallet]) so every
/// glyph inherits the active theme colour and scales consistently.
class AppIcons {
  AppIcons._();

  /// Default icon size used across the app.
  static const double defaultSize = 20;

  static const _prefix = 'assets/icons/';

  /// Draws a named icon with [size] and [color].
  ///
  /// When [color] is null the icon inherits the current icon theme color.
  static Widget icon(
    String name, {
    double? size,
    Color? color,
    BoxFit fit = BoxFit.contain,
    String? semanticLabel,
  }) {
    return SvgPicture.asset(
      '$_prefix$name.svg',
      width: size ?? defaultSize,
      height: size ?? defaultSize,
      colorFilter: color != null
          ? ColorFilter.mode(color, BlendMode.srcIn)
          : null,
      fit: fit,
      semanticsLabel: semanticLabel,
    );
  }

  /// Maps a backend category icon key to a bundled custom glyph, or null
  /// when no custom glyph exists (callers then fall back to [IconUtils]).
  static String? categoryAsset(String? key) {
    if (key == null) return null;
    final normalized = key.trim().toLowerCase();
    return _categoryAssets[normalized];
  }

  static const Map<String, String> _categoryAssets = {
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

  /// Renders the custom glyph for a category key, falling back to [fallback].
  static Widget categoryFor(
    String? key, {
    double? size,
    Color? color,
    Widget? fallback,
  }) {
    final asset = categoryAsset(key);
    if (asset != null) return icon(asset, size: size, color: color);
    return fallback ?? icon('category', size: size, color: color);
  }

  // ━━━━━━━━━━━━━━━━━━ Brand ━━━━━━━━━━━━━━━━━━

  static Widget wallet({double? size, Color? color, String? semanticLabel}) =>
      icon(
        'wallet',
        size: size,
        color: color,
        semanticLabel: semanticLabel ?? 'CashFlow',
      );

  // ━━━━━━━━━━━━━━━━━━ Navigation ━━━━━━━━━━━━━━━━━━

  static Widget home({double? size, Color? color}) =>
      icon('home', size: size, color: color, semanticLabel: 'Home');

  static Widget reports({double? size, Color? color}) =>
      icon('reports', size: size, color: color, semanticLabel: 'Reports');

  static Widget plan({double? size, Color? color}) =>
      icon('plan', size: size, color: color, semanticLabel: 'Plan');

  static Widget transactions({double? size, Color? color}) => icon(
    'transactions',
    size: size,
    color: color,
    semanticLabel: 'Transactions',
  );

  static Widget add({double? size, Color? color}) =>
      icon('add', size: size, color: color, semanticLabel: 'Add transaction');

  static Widget apps({double? size, Color? color}) =>
      icon('apps', size: size, color: color, semanticLabel: 'Apps');

  static Widget bills({double? size, Color? color}) =>
      icon('bills', size: size, color: color, semanticLabel: 'Bills');

  // ━━━━━━━━━━━━━━━━━━ Finance ━━━━━━━━━━━━━━━━━━━

  static Widget income({double? size, Color? color}) =>
      icon('income', size: size, color: color, semanticLabel: 'Income');

  static Widget expense({double? size, Color? color}) =>
      icon('expense', size: size, color: color, semanticLabel: 'Expense');

  static Widget savings({double? size, Color? color}) =>
      icon('savings', size: size, color: color, semanticLabel: 'Savings goal');

  static Widget transfer({double? size, Color? color}) =>
      icon('transfer', size: size, color: color, semanticLabel: 'Transfer');

  static Widget bill({double? size, Color? color}) =>
      icon('bill', size: size, color: color, semanticLabel: 'Bill');

  static Widget recurring({double? size, Color? color}) =>
      icon('recurring', size: size, color: color, semanticLabel: 'Recurring');

  static Widget receipt({double? size, Color? color}) =>
      icon('receipt', size: size, color: color, semanticLabel: 'Receipt');

  static Widget trendUp({double? size, Color? color}) =>
      icon('trendUp', size: size, color: color, semanticLabel: 'Trending up');

  static Widget trendDown({double? size, Color? color}) => icon(
    'trendDown',
    size: size,
    color: color,
    semanticLabel: 'Trending down',
  );

  static Widget calendar({double? size, Color? color}) =>
      icon('calendar', size: size, color: color, semanticLabel: 'Calendar');

  static Widget investment({double? size, Color? color}) =>
      icon('investment', size: size, color: color, semanticLabel: 'Investment');

  static Widget crypto({double? size, Color? color}) =>
      icon('crypto', size: size, color: color, semanticLabel: 'Cryptocurrency');

  static Widget debt({double? size, Color? color}) =>
      icon('debt', size: size, color: color, semanticLabel: 'Debt / loan');

  static Widget subscription({double? size, Color? color}) => icon(
    'subscription',
    size: size,
    color: color,
    semanticLabel: 'Subscription',
  );

  static Widget netWorth({double? size, Color? color}) =>
      icon('netWorth', size: size, color: color, semanticLabel: 'Net worth');

  // ━━━━━━━━━━━━━━━━━━ Data ━━━━━━━━━━━━━━━━━━━

  static Widget category({double? size, Color? color}) =>
      icon('category', size: size, color: color, semanticLabel: 'Category');

  static Widget account({double? size, Color? color}) =>
      icon('account', size: size, color: color, semanticLabel: 'Account');

  static Widget profile({double? size, Color? color}) =>
      icon('profile', size: size, color: color, semanticLabel: 'Profile');

  static Widget settings({double? size, Color? color}) =>
      icon('settings', size: size, color: color, semanticLabel: 'Settings');

  static Widget search({double? size, Color? color}) =>
      icon('search', size: size, color: color, semanticLabel: 'Search');

  static Widget filter({double? size, Color? color}) =>
      icon('filter', size: size, color: color, semanticLabel: 'Filter');

  static Widget empty({double? size, Color? color}) =>
      icon('empty', size: size, color: color, semanticLabel: 'Empty state');

  static Widget tag({double? size, Color? color}) =>
      icon('tag', size: size, color: color, semanticLabel: 'Tag');

  static Widget store({double? size, Color? color}) =>
      icon('store', size: size, color: color, semanticLabel: 'Merchant');

  // ━━━━━━━━━━━━━━━━━━ Actions ━━━━━━━━━━━━━━━━━━

  static Widget edit({double? size, Color? color}) =>
      icon('edit', size: size, color: color, semanticLabel: 'Edit');

  static Widget delete({double? size, Color? color}) =>
      icon('delete', size: size, color: color, semanticLabel: 'Delete');

  static Widget check({double? size, Color? color}) =>
      icon('check', size: size, color: color, semanticLabel: 'Confirm');

  static Widget close({double? size, Color? color}) =>
      icon('close', size: size, color: color, semanticLabel: 'Close');

  static Widget chevronLeft({double? size, Color? color}) =>
      icon('chevronLeft', size: size, color: color, semanticLabel: 'Previous');

  static Widget chevronRight({double? size, Color? color}) =>
      icon('chevronRight', size: size, color: color, semanticLabel: 'Next');

  static Widget arrowBack({double? size, Color? color}) =>
      icon('arrowBack', size: size, color: color, semanticLabel: 'Back');

  static Widget eye({double? size, Color? color}) =>
      icon('eye', size: size, color: color, semanticLabel: 'Show');

  static Widget eyeOff({double? size, Color? color}) =>
      icon('eyeOff', size: size, color: color, semanticLabel: 'Hide');

  static Widget warning({double? size, Color? color}) =>
      icon('warning', size: size, color: color, semanticLabel: 'Warning');

  static Widget clock({double? size, Color? color}) =>
      icon('clock', size: size, color: color, semanticLabel: 'Time');

  static Widget palette({double? size, Color? color}) =>
      icon('palette', size: size, color: color, semanticLabel: 'Appearance');

  static Widget language({double? size, Color? color}) =>
      icon('language', size: size, color: color, semanticLabel: 'Language');

  static Widget bell({double? size, Color? color}) =>
      icon('bell', size: size, color: color, semanticLabel: 'Notifications');

  static Widget bellOff({double? size, Color? color}) => icon(
    'bellOff',
    size: size,
    color: color,
    semanticLabel: 'Notifications off',
  );

  static Widget logout({double? size, Color? color}) =>
      icon('logout', size: size, color: color, semanticLabel: 'Sign out');

  static Widget shield({double? size, Color? color}) =>
      icon('shield', size: size, color: color, semanticLabel: 'Security');
}
