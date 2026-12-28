import 'package:material_ui/material_ui.dart';

/// Typography tokens. Inter is bundled with the app.
///
/// The renovation tightens the display and heading styles for an editorial
/// feel: large, tightly tracked balances, compact titles and small uppercase
/// eyebrows. Currency figures use tabular figures so digits line up in lists.
class AppTypography {
  AppTypography._();

  static const fontFamily = 'Inter';

  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static TextTheme textTheme(Color onSurface) {
    TextStyle base({
      required double size,
      required FontWeight weight,
      double? height,
      double? letterSpacing,
      Color? color,
      List<FontFeature>? features,
    }) {
      return TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: color ?? onSurface,
        fontFeatures: features,
        decoration: TextDecoration.none,
      );
    }

    return TextTheme(
      displayLarge: base(
        size: 42,
        weight: FontWeight.w700,
        height: 1.04,
        letterSpacing: -1.6,
        features: tabularFigures,
      ),
      displayMedium: base(
        size: 36,
        weight: FontWeight.w700,
        height: 1.06,
        letterSpacing: -1.2,
        features: tabularFigures,
      ),
      displaySmall: base(
        size: 30,
        weight: FontWeight.w700,
        height: 1.12,
        letterSpacing: -0.9,
        features: tabularFigures,
      ),
      headlineLarge: base(
        size: 26,
        weight: FontWeight.w700,
        height: 1.16,
        letterSpacing: -0.6,
      ),
      headlineMedium: base(
        size: 23,
        weight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.45,
      ),
      headlineSmall: base(
        size: 20,
        weight: FontWeight.w700,
        height: 1.24,
        letterSpacing: -0.35,
      ),
      titleLarge: base(
        size: 18,
        weight: FontWeight.w700,
        height: 1.28,
        letterSpacing: -0.25,
      ),
      titleMedium: base(
        size: 16,
        weight: FontWeight.w600,
        height: 1.32,
        letterSpacing: -0.15,
      ),
      titleSmall: base(size: 14, weight: FontWeight.w600, height: 1.35),
      bodyLarge: base(size: 16, weight: FontWeight.w400, height: 1.5),
      bodyMedium: base(size: 14, weight: FontWeight.w400, height: 1.5),
      bodySmall: base(size: 12, weight: FontWeight.w400, height: 1.45),
      labelLarge: base(
        size: 14,
        weight: FontWeight.w700,
        height: 1.25,
        letterSpacing: 0.1,
      ),
      labelMedium: base(
        size: 12,
        weight: FontWeight.w600,
        height: 1.3,
        letterSpacing: 0.15,
      ),
      labelSmall: base(
        size: 11,
        weight: FontWeight.w500,
        height: 1.3,
        letterSpacing: 0.2,
      ),
    );
  }
}
