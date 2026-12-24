import 'package:flutter/material.dart';

/// Brand palette: iris violet primary, royal blue secondary and warm neutrals.
///
/// The palette takes cues from two visual references: a soft violet finance
/// dashboard with warm off-white surfaces and a blue illustrated onboarding
/// flow. Old token names (`emerald`, `indigo`, ...) are kept as aliases so
/// existing data-driven widgets continue to compile and pick up the refresh.
class AppColors {
  AppColors._();

  // Brand
  static const iris = Color(0xFF6558F5);
  static const irisBright = Color(0xFF9D92FF);
  static const irisDeep = Color(0xFF372BA8);
  static const irisSoft = Color(0xFFECE9FF);
  static const irisMist = Color(0xFFF4F2FF);

  static const royal = Color(0xFF3F5BF6);
  static const royalBright = Color(0xFF7C91FF);
  static const royalDeep = Color(0xFF2536C4);
  static const royalSoft = Color(0xFFE4E9FF);

  static const lavender = Color(0xFFB6A9FF);

  // Semantic aliases
  static const emerald = Color(0xFF15B77E);
  static const emeraldStrong = Color(0xFF0A9163);
  static const emeraldDeep = Color(0xFF063D2C);
  static const emeraldSoft = Color(0xFFE1F7EE);
  static const emeraldBright = Color(0xFF56DDAE);

  static const indigo = iris;
  static const indigoBright = irisBright;
  static const indigoDeep = irisDeep;
  static const indigoSoft = irisSoft;

  // Accents
  static const coral = Color(0xFFFF6B4A);
  static const coralSoft = Color(0xFFFFEFEA);
  static const coralDeep = Color(0xFF9E2F17);
  static const coralBright = Color(0xFFFFA38C);

  static const amber = Color(0xFFF6A723);
  static const amberSoft = Color(0xFFFFF4DC);
  static const amberDeep = Color(0xFF7A4A05);
  static const amberBright = Color(0xFFFFD48A);

  static const sky = Color(0xFF2FA8FF);
  static const skySoft = Color(0xFFE6F5FF);
  static const skyDeep = Color(0xFF0B4C7E);
  static const skyBright = Color(0xFF8FD4FF);

  static const blush = Color(0xFFEC4899);

  // Light surfaces
  static const cream = Color(0xFFF7F4EF);
  static const creamDeep = Color(0xFFEFEAE3);
  static const lightBackground = cream;
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceLow = Color(0xFFFBF9F6);
  static const ink = Color(0xFF17142B);
  static const inkMuted = Color(0xFF6E6885);
  static const inkSoft = Color(0xFF9B95AD);
  static const border = Color(0xFFE4DFEC);
  static const borderSoft = Color(0xFFEFEBF4);

  // Dark surfaces
  static const darkBackground = Color(0xFF0F0D1D);
  static const darkSurface = Color(0xFF19162C);
  static const darkSurfaceLow = Color(0xFF151226);
  static const darkInk = Color(0xFFF5F3FF);
  static const darkInkMuted = Color(0xFFA7A2BD);
  static const darkBorder = Color(0xFF322C4D);
  static const darkBorderSoft = Color(0xFF28233F);

  // Semantic finance colors
  static const income = emeraldStrong;
  static const incomeDark = emeraldBright;
  static const expense = Color(0xFFE5484D);
  static const expenseDark = Color(0xFFFF8A8F);

  static const positive = emeraldStrong;
  static const positiveDark = emeraldBright;
  static const negative = Color(0xFFE5484D);
  static const negativeDark = Color(0xFFFF8A8F);

  // Gradients
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF9B7BFF), Color(0xFF7357F6), Color(0xFF5644E8)],
  );

  static const authGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6678FF), Color(0xFF4C5CF0), Color(0xFF3730C9)],
  );

  static const primaryGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF6C5CF6), Color(0xFF4B54EF)],
  );

  static const coralGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF9475), Color(0xFFFF5D46)],
  );

  static const mintGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF49D6A8), Color(0xFF12A97B)],
  );

  static const amberGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFD36E), Color(0xFFF59E0B)],
  );

  /// Default category/account swatches (hex strings stored in the API).
  static const swatches = <String>[
    '#6558F5',
    '#2FA8FF',
    '#15B77E',
    '#F6A723',
    '#FF6B4A',
    '#EC4899',
    '#3F5BF6',
    '#14B8A6',
    '#FB923C',
    '#8B87A3',
  ];

  static Color fromHex(String? hex, {Color fallback = iris}) {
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
      ? AppColors.positiveDark
      : AppColors.positive;

  Color get negative => brightness == Brightness.dark
      ? AppColors.negativeDark
      : AppColors.negative;

  Color get accent =>
      brightness == Brightness.dark ? AppColors.irisBright : AppColors.iris;

  Color get accentSoft =>
      brightness == Brightness.dark ? AppColors.irisDeep : AppColors.irisSoft;

  Color get primarySoft => brightness == Brightness.dark
      ? const Color(0xFF2B2468)
      : AppColors.irisSoft;

  /// Soft tinted panel for positive figures.
  Color get positiveSoft => brightness == Brightness.dark
      ? const Color(0xFF123B30)
      : AppColors.emeraldSoft;

  /// Soft tinted panel for negative figures.
  Color get negativeSoft => brightness == Brightness.dark
      ? const Color(0xFF472026)
      : AppColors.coralSoft;

  /// Soft tinted panel for tertiary / warning figures.
  Color get warningSoft => brightness == Brightness.dark
      ? const Color(0xFF463112)
      : AppColors.amberSoft;

  /// Soft tinted panel for small blue accents.
  Color get info =>
      brightness == Brightness.dark ? AppColors.skyBright : AppColors.sky;

  Color get infoSoft => brightness == Brightness.dark
      ? const Color(0xFF14344F)
      : AppColors.skySoft;

  /// Shadow used for floating cards and buttons.
  Color get softShadow => brightness == Brightness.dark
      ? const Color(0x66000000)
      : const Color(0x1F35236B);
}
