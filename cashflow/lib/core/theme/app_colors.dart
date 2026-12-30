import 'package:material_ui/material_ui.dart';

/// Brand palette: warm ivory canvas, ink-black surfaces and a tangerine accent.
///
/// The renovation moves away from the cool violet-blue dashboard look toward
/// an editorial, paper-like palette. Ink is the primary action colour, the
/// tangerine accent adds energy, and semantic green/red stay reserved for
/// money figures. Old token names (`iris`, `royal`, `indigo`, ...) are kept as
/// aliases so existing widgets continue to compile and pick up the refresh.
class AppColors {
  AppColors._();

  // Brand accent — tangerine
  static const iris = Color(0xFFE4612C);
  static const irisBright = Color(0xFFFFA27C);
  static const irisDeep = Color(0xFF7A2E0E);

  /// Deeper tangerine reserved for text and icons on light surfaces.
  static const irisInk = Color(0xFFB54518);
  static const irisSoft = Color(0xFFFCE9DF);
  static const irisMist = Color(0xFFFDF6F1);

  // Ink / charcoal
  static const royal = Color(0xFF23201C);
  static const royalBright = Color(0xFF57524A);
  static const royalDeep = Color(0xFF12110F);
  static const royalSoft = Color(0xFFEFE9DF);

  static const lavender = Color(0xFFE7D8C7);

  // Semantic aliases
  static const emerald = Color(0xFF1E9E6A);
  static const emeraldStrong = Color(0xFF0E7C52);
  static const emeraldDeep = Color(0xFF0A3B2B);
  static const emeraldSoft = Color(0xFFE2F3EA);
  static const emeraldBright = Color(0xFF5ED29B);

  static const indigo = iris;
  static const indigoBright = irisBright;
  static const indigoDeep = irisDeep;
  static const indigoSoft = irisSoft;

  // Accents
  static const coral = Color(0xFFD75A3C);
  static const coralSoft = Color(0xFFFBEDE8);
  static const coralDeep = Color(0xFF7C2A18);
  static const coralBright = Color(0xFFF79E85);

  static const amber = Color(0xFFD99A2B);
  static const amberSoft = Color(0xFFFBF1DC);
  static const amberDeep = Color(0xFF74490A);
  static const amberBright = Color(0xFFF4CC80);

  /// Accessible amber reserved for warning text and icons on light surfaces.
  static const amberInk = Color(0xFF95570B);

  static const sky = Color(0xFF2A6F9C);
  static const skySoft = Color(0xFFE6F1F7);
  static const skyDeep = Color(0xFF0F3E5C);
  static const skyBright = Color(0xFF8DC2E0);

  static const blush = Color(0xFFC05A79);

  // Light surfaces — warm paper canvas
  static const cream = Color(0xFFF4F0E8);
  static const creamDeep = Color(0xFFEAE4D8);
  static const lightBackground = cream;
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceLow = Color(0xFFFBF8F2);
  static const ink = Color(0xFF1B1916);
  static const inkMuted = Color(0xFF635E55);
  static const inkSoft = Color(0xFF8E887C);
  static const border = Color(0xFFE7E0D3);
  static const borderSoft = Color(0xFFF2EDE4);

  // Dark surfaces — warm charcoal
  static const darkBackground = Color(0xFF0F0E0C);
  static const darkSurface = Color(0xFF1A1815);
  static const darkSurfaceLow = Color(0xFF141210);
  static const darkSurfaceContainer = Color(0xFF211E1A);
  static const darkSurfaceHigh = Color(0xFF2B2721);
  static const darkSurfaceHighest = Color(0xFF36312A);
  static const darkInk = Color(0xFFF7F3EA);
  static const darkInkMuted = Color(0xFFB0A89A);
  static const darkBorder = Color(0xFF302C25);
  static const darkBorderSoft = Color(0xFF25221D);

  // Semantic finance colors
  static const income = emeraldStrong;
  static const incomeDark = emeraldBright;
  static const expense = Color(0xFFBE3B35);
  static const expenseDark = Color(0xFFFF9C92);

  static const positive = emeraldStrong;
  static const positiveDark = emeraldBright;
  static const negative = expense;
  static const negativeDark = expenseDark;

  // Gradients

  /// Deep charcoal-to-espresso hero gradient for the dashboard and plan cards.
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF12110F), Color(0xFF241F19), Color(0xFF3D2A1B)],
    stops: [0.0, 0.55, 1.0],
  );

  static const authGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1E1B17), Color(0xFF2C2620), Color(0xFF40301F)],
  );

  static const primaryGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF2A2620), Color(0xFF14120F)],
  );

  /// Warm cream button gradient used in dark mode so primary actions keep
  /// strong contrast against dark surfaces.
  static const primaryGradientOnDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFCF8F0), Color(0xFFE7DFD0)],
  );

  /// Warm espresso gradient used on the transaction detail hero card.
  static const transactionGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3E3024), Color(0xFF2A221B), Color(0xFF171411)],
  );

  static const coralGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF9475), Color(0xFFE4612C)],
  );

  static const mintGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4FD6A1), Color(0xFF149A6B)],
  );

  static const amberGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF5CE7E), Color(0xFFDD9820)],
  );

  /// Default category/account swatches (hex strings stored in the API).
  static const swatches = <String>[
    '#E4612C',
    '#D99A2B',
    '#1E9E6A',
    '#3F86B5',
    '#C05A79',
    '#8A6FC2',
    '#23201C',
    '#5B8C7B',
    '#B5763E',
    '#8E887D',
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

  /// Lifts very dark swatches so badges, icons and charts keep their hue and
  /// stay legible on dark surfaces. Bright swatches pass through untouched.
  static Color forDarkSurface(Color color, {double amount = 0.32}) {
    if (color.computeLuminance() >= 0.32) return color;
    return Color.lerp(color, Colors.white, amount) ?? color;
  }

  /// Foreground that stays legible when drawn on top of a colour swatch.
  static Color onSwatch(Color color) {
    return color.computeLuminance() > 0.34 ? ink : Colors.white;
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

  /// Tangerine brand accent tuned for text and icon contrast.
  Color get accent => brightness == Brightness.dark
      ? AppColors.irisBright
      : AppColors.irisInk;

  Color get accentSoft => brightness == Brightness.dark
      ? const Color(0xFF3D2213)
      : AppColors.irisSoft;

  /// Warm paper surface used for insight and highlight banners.
  Color get accentWash => brightness == Brightness.dark
      ? const Color(0xFF231D16)
      : const Color(0xFFFFF7F1);

  Color get accentWashBorder => brightness == Brightness.dark
      ? const Color(0xFF3B3026)
      : const Color(0xFFF3E5D9);

  /// Soft sand panel tied to the ink primary.
  Color get primarySoft => brightness == Brightness.dark
      ? const Color(0xFF2A2620)
      : AppColors.royalSoft;

  /// Soft tinted panel for positive figures.
  Color get positiveSoft => brightness == Brightness.dark
      ? const Color(0xFF12352A)
      : AppColors.emeraldSoft;

  /// Soft tinted panel for negative figures.
  Color get negativeSoft => brightness == Brightness.dark
      ? const Color(0xFF3F1F1F)
      : const Color(0xFFFAE9E6);

  /// Accessible amber for warning text, icons and progress fills.
  Color get warning => brightness == Brightness.dark
      ? AppColors.amberBright
      : AppColors.amberInk;

  /// Soft tinted panel for tertiary / warning figures.
  Color get warningSoft => brightness == Brightness.dark
      ? const Color(0xFF3A2C14)
      : AppColors.amberSoft;

  /// Soft tinted panel for small blue accents.
  Color get info =>
      brightness == Brightness.dark ? AppColors.skyBright : AppColors.sky;

  Color get infoSoft => brightness == Brightness.dark
      ? const Color(0xFF16303F)
      : AppColors.skySoft;

  /// Shadow used for floating cards and buttons.
  Color get softShadow => brightness == Brightness.dark
      ? const Color(0x73000000)
      : const Color(0x1F2B2418);
}
