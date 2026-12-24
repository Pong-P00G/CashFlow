import 'package:flutter/widgets.dart';

/// Spacing and radius tokens.
class AppSpacing {
  AppSpacing._();

  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  static const double radiusSm = 12;
  static const double radiusMd = 16;
  static const double radiusCard = 22;
  static const double radiusLg = 28;
  static const double radiusXl = 34;
  static const double radiusPill = 999;

  static const screenPadding = EdgeInsets.symmetric(horizontal: 16);

  static const gapXs = SizedBox(height: xs);
  static const gapSm = SizedBox(height: sm);
  static const gapMd = SizedBox(height: md);
  static const gapLg = SizedBox(height: lg);
  static const gapXl = SizedBox(height: xl);
  static const gapXxl = SizedBox(height: xxl);
}
