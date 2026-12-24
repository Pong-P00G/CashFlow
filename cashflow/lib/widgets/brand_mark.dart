import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';

/// Rounded square logo mark with the CashFlow wallet glyph.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 44, this.onGradient = false});

  final double size;
  final bool onGradient;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.32);
    if (onGradient) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: radius,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.42),
            width: 1.2,
          ),
        ),
        child: Icon(
          Icons.account_balance_wallet_rounded,
          color: Colors.white,
          size: size * 0.54,
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppColors.iris.withValues(alpha: 0.32),
            blurRadius: 18,
            offset: Offset(0, size * 0.18),
            spreadRadius: -size * 0.12,
          ),
        ],
      ),
      child: Icon(
        Icons.account_balance_wallet_rounded,
        color: Colors.white,
        size: size * 0.54,
      ),
    );
  }
}

/// Logo mark plus the CashFlow wordmark.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({
    super.key,
    this.onGradient = false,
    this.markSize = 38,
    this.fontSize = 20,
    this.color,
  });

  final bool onGradient;
  final double markSize;
  final double fontSize;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: markSize, onGradient: onGradient),
        SizedBox(width: markSize * 0.28),
        Text(
          AppConfig.appName,
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: color ?? (onGradient ? Colors.white : AppColors.ink),
          ),
        ),
      ],
    );
  }
}
