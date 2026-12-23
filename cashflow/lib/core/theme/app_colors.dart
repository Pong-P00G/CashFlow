import 'package:flutter/material.dart';

/// Brand palette: emerald primary, indigo accent.
class AppColors {
  AppColors._();

  static const emerald = Color(0xFF10B981);
  static const emeraldStrong = Color(0xFF059669);
  static const emeraldDeep = Color(0xFF064E3B);
  static const emeraldSoft = Color(0xFFD1FAE5);
  static const emeraldBright = Color(0xFF34D399);

  static const indigo = Color(0xFF6366F1);
  static const indigoBright = Color(0xFF818CF8);
  static const indigoDeep = Color(0xFF312E81);
  static const indigoSoft = Color(0xFFE0E7FF);

  static const lightBackground = Color(0xFFF6F7F9);
  static const lightSurface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF111827);
  static const inkMuted = Color(0xFF6B7280);
  static const inkSoft = Color(0xFF9CA3AF);
  static const border = Color(0xFFD7DBE0);
  static const borderSoft = Color(0xFFE8EBEF);

  static const darkBackground = Color(0xFF121417);
  static const darkSurface = Color(0xFF1C1F24);
  static const darkInk = Color(0xFFF3F4F6);
  static const darkInkMuted = Color(0xFF9CA3AF);
  static const darkBorder = Color(0xFF343A43);
  static const darkBorderSoft = Color(0xFF282D35);

  static const income = emeraldStrong;
  static const incomeDark = emeraldBright;
  static const expense = Color(0xFFDC2626);
  static const expenseDark = Color(0xFFF87171);

  static const positive = emeraldStrong;
  static const positiveDark = emeraldBright;
  static const negative = Color(0xFFDC2626);
  static const negativeDark = Color(0xFFF87171);

  /// Default category swatches (hex strings stored in the API).
  static const swatches = <String>[
    '#10B981',
    '#6366F1',
    '#F59E0B',
    '#EF4444',
    '#0EA5E9',
    '#8B5CF6',
    '#EC4899',
    '#14B8A6',
    '#F97316',
    '#64748B',
  ];

  static Color fromHex(String? hex, {Color fallback = indigo}) {
    if (hex == null) return fallback;
    var value = hex.trim().replaceFirst('#', '');
    if (value.length == 3) {
      value = value.split('').map((c) => '$c$c').join();
    }
    if (value.length == 6) value = 'FF$value';
    final parsed = int.tryParse(value, radix: 16);
    return parsed == null ? fallback : Color(parsed);
  }

  static String toHex(Color color) {
    final value = color.toARGB32() & 0xFFFFFF;
    return '#${value.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }
}

/// Semantic colors that depend on brightness.
extension FinanceColors on ColorScheme {
  Color get positive => brightness == Brightness.dark
      ? AppColors.incomeDark
      : AppColors.income;

  Color get negative => brightness == Brightness.dark
      ? AppColors.expenseDark
      : AppColors.expense;

  Color get accent => brightness == Brightness.dark
      ? AppColors.indigoBright
      : AppColors.indigo;

  Color get accentSoft => brightness == Brightness.dark
      ? AppColors.indigoDeep
      : AppColors.indigoSoft;

  Color get primarySoft => brightness == Brightness.dark
      ? AppColors.emeraldDeep
      : AppColors.emeraldSoft;
}
