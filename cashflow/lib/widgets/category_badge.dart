import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/icon_utils.dart';

/// Round colored icon used for categories and accounts.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({
    super.key,
    this.icon,
    this.colorHex,
    this.iconData,
    this.size = 42,
  });

  final String? icon;
  final String? colorHex;
  final IconData? iconData;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final baseColor = colorHex == null
        ? scheme.accent
        : AppColors.fromHex(colorHex, fallback: scheme.accent);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: Icon(
        iconData ?? IconUtils.category(icon),
        size: size * 0.48,
        color: baseColor,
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height,
        backgroundColor: scheme.surfaceContainerHighest,
        valueColor: AlwaysStoppedAnimation<Color>(color ?? scheme.primary),
      ),
    );
  }
}
