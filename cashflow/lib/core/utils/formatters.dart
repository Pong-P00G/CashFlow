import 'package:intl/intl.dart';

import '../../models/currency.dart';

/// Display formatting for money and dates.
class Formatters {
  Formatters._();

  static String money(
    double amount, {
    String currency = 'USD',
    bool alwaysShowSign = false,
  }) {
    final info = AppCurrency.byCode(currency);
    final formatter = NumberFormat.currency(
      locale: 'en_US',
      symbol: info.symbol,
      decimalDigits: info.decimalPlaces,
    );
    final text = formatter.format(amount.abs());
    final sign = amount < 0
        ? '-'
        : alwaysShowSign && amount > 0
        ? '+'
        : '';
    return '$sign$text';
  }

  static String compactMoney(double amount, {String currency = 'USD'}) {
    final info = AppCurrency.byCode(currency);
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (abs >= 1000000) {
      return '$sign${info.symbol}${(abs / 1000000).toStringAsFixed(1)}M';
    }
    if (abs >= 10000) {
      return '$sign${info.symbol}${(abs / 1000).toStringAsFixed(1)}k';
    }
    return money(amount, currency: currency);
  }

  static String date(DateTime value) => DateFormat('MMM d, yyyy').format(value);

  static String dateTime(DateTime value) =>
      DateFormat('MMM d, yyyy • h:mm a').format(value);

  static String monthYear(DateTime value) =>
      DateFormat('MMMM yyyy').format(value);

  static String shortMonth(DateTime value) => DateFormat('MMM').format(value);

  static String weekdayDay(DateTime value) =>
      DateFormat('EEE, MMM d').format(value);

  static String dayLabel(DateTime value) {
    final now = DateTime.now();
    final day = DateTime(value.year, value.month, value.day);
    final today = DateTime(now.year, now.month, now.day);
    final difference = today.difference(day).inDays;
    if (difference == 0) return 'Today';
    if (difference == 1) return 'Yesterday';
    return DateFormat('MMM d, yyyy').format(value);
  }

  static String percent(double ratio) {
    final clamped = ratio.clamp(0.0, 9.99);
    return '${(clamped * 100).round()}%';
  }

  static String initials(String? name, {String? fallback}) {
    final source = (name ?? '').trim();
    if (source.isEmpty) {
      final mail = (fallback ?? '').trim();
      return mail.isEmpty ? '?' : mail.substring(0, 1).toUpperCase();
    }
    final parts = source.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }
}
