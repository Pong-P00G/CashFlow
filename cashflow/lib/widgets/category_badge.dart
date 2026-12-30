import 'package:material_ui/material_ui.dart';

import '../core/icons/app_icons.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/icon_utils.dart';

/// Tinted squircle icon tile used for categories, accounts and list rows.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({
    super.key,
    this.icon,
    this.colorHex,
    this.iconData,
    this.size = 36,
  });

  final String? icon;
  final String? colorHex;
  final IconData? iconData;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final rawColor = colorHex == null
        ? scheme.accent
        : AppColors.fromHex(colorHex, fallback: scheme.accent);
    final baseColor = isDark ? AppColors.forDarkSurface(rawColor) : rawColor;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(size * 0.30),
        border: Border.all(
          color: baseColor.withValues(alpha: isDark ? 0.26 : 0.16),
        ),
      ),
      child: iconData != null
          ? Icon(iconData, size: size * 0.46, color: baseColor)
          : AppIcons.categoryFor(
              icon,
              size: size * 0.46,
              color: baseColor,
              fallback: Icon(
                IconUtils.category(icon),
                size: size * 0.46,
                color: baseColor,
              ),
            ),
    );
  }
}

/// Horizontal progress bar with a clamped value.
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.value,
    this.color,
    this.height = 8,
  });

  final double value;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final progress = value.clamp(0.0, 1.0);
    final colorValue = color ?? scheme.primary;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: progress,
        minHeight: height,
        backgroundColor: scheme.surfaceContainerHigh,
        valueColor: AlwaysStoppedAnimation<Color>(colorValue),
      ),
    );
  }
}
