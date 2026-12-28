import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

/// Compact circular icon button used for primary app-bar actions.
///
/// Keeps the standard 48px touch target while drawing a soft tinted circle
/// that matches the rounded cards and hero surfaces across the app.
class AppBarAction extends StatelessWidget {
  const AppBarAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.emphasized = true,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = emphasized
        ? scheme.primarySoft
        : scheme.surfaceContainerLow;
    if (onPressed == null) {
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: IconButton(
          tooltip: tooltip,
          onPressed: null,
          style: IconButton.styleFrom(
            fixedSize: const Size(42, 42),
            minimumSize: const Size(42, 42),
            backgroundColor: background.withValues(alpha: 0.5),
            foregroundColor: scheme.onSurface.withValues(alpha: 0.35),
            shape: CircleBorder(
              side: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            padding: EdgeInsets.zero,
          ),
          icon: Icon(icon, size: 21),
        ),
      );
    }
    final foreground = emphasized ? scheme.primary : scheme.onSurface;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          fixedSize: const Size(42, 42),
          minimumSize: const Size(42, 42),
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: background.withValues(alpha: 0.5),
          disabledForegroundColor: foreground.withValues(alpha: 0.4),
          shape: CircleBorder(
            side: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          padding: EdgeInsets.zero,
        ),
        icon: Icon(icon, size: 21),
      ),
    );
  }
}
