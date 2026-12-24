import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';

/// Soft rounded surface used across the app.
///
/// Cards sit on a warm off-white canvas with a hairline border and a soft
/// violet-tinted shadow. Pass [gradient] for a coloured feature card.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.color,
    this.gradient,
    this.borderRadius,
    this.borderSide,
    this.shadow,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Gradient? gradient;
  final BorderRadius? borderRadius;
  final BorderSide? borderSide;
  final List<BoxShadow>? shadow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = borderRadius ?? BorderRadius.circular(AppSpacing.radiusCard);
    final side =
        borderSide ??
        BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.8));
    final shadows =
        shadow ??
        <BoxShadow>[
          BoxShadow(
            color: scheme.softShadow,
            blurRadius: 26,
            offset: const Offset(0, 12),
            spreadRadius: -14,
          ),
        ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: gradient == null ? (color ?? scheme.surface) : null,
        gradient: gradient,
        borderRadius: radius,
        border: side == BorderSide.none ? null : Border.fromBorderSide(side),
        boxShadow: gradient != null ? shadow ?? const <BoxShadow>[] : shadows,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
