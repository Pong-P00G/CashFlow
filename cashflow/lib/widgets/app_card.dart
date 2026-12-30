import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';

/// Paper-like rounded surface used across the app.
///
/// Cards sit on a warm ivory canvas with a hairline border and a low, soft
/// shadow. Pass [gradient] for a feature card.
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
    final side = borderSide ?? BorderSide(color: scheme.outline);
    final shadows =
        shadow ??
        <BoxShadow>[
          BoxShadow(
            color: scheme.softShadow,
            blurRadius: 18,
            offset: const Offset(0, 6),
            spreadRadius: -8,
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
          hoverColor: gradient != null
              ? Colors.white.withValues(alpha: 0.10)
              : scheme.accent.withValues(
                  alpha: scheme.brightness == Brightness.dark ? 0.16 : 0.10,
                ),
          highlightColor: gradient != null
              ? Colors.white.withValues(alpha: 0.16)
              : scheme.accent.withValues(
                  alpha: scheme.brightness == Brightness.dark ? 0.22 : 0.15,
                ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
