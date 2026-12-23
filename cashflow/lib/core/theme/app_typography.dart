import 'package:flutter/material.dart';

/// Typography tokens. Inter is bundled with the app.
///
/// Headings and balances use SemiBold/Bold (600-700).
/// Body text and labels use Regular/Medium (400-500).
/// Currency figures use tabular figures so digits line up in lists.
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
      );
    }

    return TextTheme(
      displayLarge: base(
        size: 36,
        weight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.8,
        features: tabularFigures,
      ),
      displayMedium: base(
        size: 32,
        weight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.6,
        features: tabularFigures,
      ),
      displaySmall: base(
        size: 28,
        weight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.4,
        features: tabularFigures,
      ),
      headlineLarge: base(
        size: 26,
        weight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.3,
      ),
      headlineMedium: base(
        size: 22,
        weight: FontWeight.w700,
        height: 1.25,
        letterSpacing: -0.2,
      ),
      headlineSmall: base(size: 20, weight: FontWeight.w600, height: 1.3),
      titleLarge: base(size: 18, weight: FontWeight.w600, height: 1.3),
      titleMedium: base(size: 16, weight: FontWeight.w600, height: 1.35),
      titleSmall: base(size: 14, weight: FontWeight.w600, height: 1.35),
      bodyLarge: base(size: 16, weight: FontWeight.w400, height: 1.5),
      bodyMedium: base(size: 14, weight: FontWeight.w400, height: 1.5),
      bodySmall: base(size: 12, weight: FontWeight.w400, height: 1.45),
      labelLarge: base(size: 14, weight: FontWeight.w600, height: 1.3),
      labelMedium: base(size: 12, weight: FontWeight.w500, height: 1.3),
      labelSmall: base(size: 11, weight: FontWeight.w500, height: 1.3),
    );
  }
}
