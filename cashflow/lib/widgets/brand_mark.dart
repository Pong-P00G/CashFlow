import 'package:material_ui/material_ui.dart';

import '../core/config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';

/// Brand logo mark. Uses the gradient app icon on light surfaces and the
/// transparent wallet symbol on gradient/dark surfaces.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 44, this.onGradient = false});

  final double size;
  final bool onGradient;

  static const _appIcon = 'assets/brand/app_icon.png';
  static const _symbol = 'assets/brand/logo_symbol.png';

  @override
  Widget build(BuildContext context) {
    final asset = onGradient ? _symbol : _appIcon;
    return Semantics(
      image: true,
      label: AppConfig.appName,
      child: Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
    );
  }
}

/// Primary logo lockup.
///
/// On light surfaces this uses the supplied horizontal CashFlow logo. On
/// gradient/dark surfaces it pairs the transparent symbol with a white
/// wordmark so contrast stays strong.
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

  static const _horizontalLogo = 'assets/brand/logo_horizontal.png';

  @override
  Widget build(BuildContext context) {
    if (!onGradient && color == null) {
      return Image.asset(
        _horizontalLogo,
        height: markSize * 1.45,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        semanticLabel: AppConfig.appName,
      );
    }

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
