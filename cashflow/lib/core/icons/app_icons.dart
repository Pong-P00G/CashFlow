import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Central icon library for CashFlow.
///
/// All custom icons live in `assets/icons/*.svg` and are exposed here so the
/// rest of the app references semantic names (e.g. `AppIcons.wallet`) rather
/// than raw asset paths. Icons honor the theme color and a default size.
class AppIcons {
  AppIcons._();

  /// Default icon size used across the app.
  static const double defaultSize = 24;

  static const _prefix = 'assets/icons/';

  /// Draws a named icon with [size] and [color].
  ///
  /// When [color] is null the icon inherits the current icon theme color.
  static Widget icon(String name, {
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

  // ━━━━━━━━━━━━━━━━━━ Brand ━━━━━━━━━━━━━━━━━━

  static Widget wallet({
    double? size,
    Color? color,
    String? semanticLabel,
  }) =>
      icon('wallet',
          size: size, color: color, semanticLabel: semanticLabel ?? 'CashFlow');

  // ━━━━━━━━━━━━━━━━━━ Navigation ━━━━━━━━━━━━━━━━━━

  static Widget home({double? size, Color? color}) =>
      icon('home', size: size, color: color, semanticLabel: 'Home');

  static Widget reports({double? size, Color? color}) =>
      icon('reports', size: size, color: color, semanticLabel: 'Reports');

  static Widget plan({double? size, Color? color}) =>
      icon('plan', size: size, color: color, semanticLabel: 'Plan');

  static Widget transactions({double? size, Color? color}) =>
      icon('transactions',
          size: size, color: color, semanticLabel: 'Transactions');

  static Widget add({double? size, Color? color}) =>
      icon('add', size: size, color: color, semanticLabel: 'Add transaction');

  // ━━━━━━━━━━━━━━━━━━ Finance ━━━━━━━━━━━━━━━━━━━

  static Widget income({double? size, Color? color}) =>
      icon('income', size: size, color: color, semanticLabel: 'Income');

  static Widget expense({double? size, Color? color}) =>
      icon('expense', size: size, color: color, semanticLabel: 'Expense');

  static Widget savings({double? size, Color? color}) =>
      icon('savings', size: size, color: color, semanticLabel: 'Savings goal');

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
}
