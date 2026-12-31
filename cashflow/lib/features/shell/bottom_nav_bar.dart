import 'package:material_ui/material_ui.dart';

import '../../core/icons/app_icons.dart';
import '../../core/language/app_localizations.dart';
import '../../core/motion/app_motion.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Branch index of the "My plan" (budgets) tab, which lives in the shell but
/// outside the four primary tabs. The Apps trigger highlights for it.
const int kPlanBranchIndex = 2;

/// Restyled floating bottom navigation dock.
///
/// A warm ink (light) or paper (dark) capsule holds the four primary tabs
/// around a cut-out tangerine add button. A matching squircle "Apps" button
/// sits beside the capsule and opens the app drawer.
class FloatingBottomBar extends StatelessWidget {
  const FloatingBottomBar({
    super.key,
    required this.currentIndex,
    required this.onSelected,
    required this.onAdd,
    required this.onOpenApps,
  });

  /// Active branch index in the stateful shell route.
  final int currentIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback onAdd;
  final VoidCallback onOpenApps;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final items = _items(l10n);
    final isDark = scheme.brightness == Brightness.dark;

    final dock = scheme.inverseSurface;
    final onDock = scheme.onInverseSurface;
    final activeFill = isDark ? AppColors.irisInk : AppColors.iris;
    const onActive = Colors.white;
    final dockBorder = isDark
        ? scheme.outline
        : Colors.white.withValues(alpha: 0.08);
    final appsActive = currentIndex == kPlanBranchIndex;

    final compact = MediaQuery.sizeOf(context).width < 360;
    final hPad = compact ? 12.0 : 16.0;
    final dockGap = compact ? 6.0 : 8.0;
    final appsSize = compact ? 52.0 : 56.0;
    final centerGap = compact ? 56.0 : 64.0;
    final addSize = compact ? 56.0 : 60.0;
    final totalHeight = compact ? 74.0 : 78.0;
    final dockHeight = compact ? 62.0 : 66.0;

    final dockShadows = <BoxShadow>[
      BoxShadow(
        color: AppColors.iris.withValues(alpha: isDark ? 0.14 : 0.18),
        blurRadius: 28,
        offset: const Offset(0, 10),
        spreadRadius: -8,
      ),
      BoxShadow(
        color: scheme.softShadow,
        blurRadius: isDark ? 18 : 24,
        offset: const Offset(0, 12),
        spreadRadius: -10,
      ),
    ];

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: hPad),
        child: Center(
          // Keep the bar at its intrinsic height inside Scaffold's bottom slot;
          // without heightFactor it would stretch and squeeze the page body.
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SizedBox(
              height: totalHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          height: dockHeight,
                          decoration: BoxDecoration(
                            color: dock,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusCard + 4,
                            ),
                            border: Border.all(color: dockBorder),
                            boxShadow: dockShadows,
                          ),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusCard + 4,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Row(
                              children: [
                                for (final item in items.take(2))
                                  Expanded(
                                    child: _NavButton(
                                      item: item,
                                      selected:
                                          currentIndex == item.branchIndex,
                                      activeFill: activeFill,
                                      onActive: onActive,
                                      onDock: onDock,
                                      onTap: () =>
                                          onSelected(item.branchIndex),
                                    ),
                                  ),
                                SizedBox(width: centerGap),
                                for (final item in items.skip(2))
                                  Expanded(
                                    child: _NavButton(
                                      item: item,
                                      selected:
                                          currentIndex == item.branchIndex,
                                      activeFill: activeFill,
                                      onActive: onActive,
                                      onDock: onDock,
                                      onTap: () =>
                                          onSelected(item.branchIndex),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: 0,
                          child: _CenterAddButton(
                            size: addSize,
                            label: l10n.addTransaction,
                            onTap: onAdd,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: dockGap),
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: (totalHeight - dockHeight) / 2,
                    ),
                    child: _AppsButton(
                      size: appsSize,
                      label: l10n.apps,
                      selected: appsActive,
                      background: appsActive ? activeFill : dock,
                      foreground: appsActive ? onActive : onDock,
                      borderColor: appsActive ? Colors.transparent : dockBorder,
                      glow: appsActive
                          ? AppColors.iris.withValues(
                              alpha: isDark ? 0.32 : 0.40,
                            )
                          : null,
                      onTap: onOpenApps,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItemData {
  const _NavItemData({
    required this.branchIndex,
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  /// Index of the matching branch in the stateful shell route.
  final int branchIndex;

  /// Asset name (without extension) resolved through [AppIcons].
  final String icon;
  final String selectedIcon;
  final String label;
}

List<_NavItemData> _items(AppLocalizations l10n) {
  return [
    _NavItemData(
      branchIndex: 0,
      icon: 'home',
      selectedIcon: 'home',
      label: l10n.home,
    ),
    _NavItemData(
      branchIndex: 1,
      icon: 'transactions',
      selectedIcon: 'transactions',
      label: l10n.activity,
    ),
    _NavItemData(
      branchIndex: 4,
      icon: 'netWorth',
      selectedIcon: 'netWorth',
      label: l10n.netWorth,
    ),
    _NavItemData(
      branchIndex: 3,
      icon: 'reports',
      selectedIcon: 'reports',
      label: l10n.insights,
    ),
  ];
}

class _NavButton extends StatefulWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.activeFill,
    required this.onActive,
    required this.onDock,
    required this.onTap,
  });

  final _NavItemData item;
  final bool selected;
  final Color activeFill;
  final Color onActive;
  final Color onDock;
  final VoidCallback onTap;

  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton> {
  bool _pressed = false;

  void _onTapDown(_) => setState(() => _pressed = true);
  void _onTapUp(_) => setState(() => _pressed = false);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSelected = widget.selected;
    final onDock = widget.onDock;
    final iconColor = isSelected
        ? widget.onActive
        : onDock.withValues(alpha: 0.68);
    final labelColor = isSelected
        ? onDock
        : onDock.withValues(alpha: 0.60);
    // Selected icon sits slightly larger; press pulls it back for tactile
    // feedback.
    final scale = isSelected ? 1.05 : 1.0;
    final pressedScale = _pressed ? 0.88 : 1.0;

    return Semantics(
      selected: isSelected,
      button: true,
      label: widget.item.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onTapDown: _onTapDown,
          onTapUp: _onTapUp,
          onTapCancel: () => setState(() => _pressed = false),
          borderRadius: BorderRadius.circular(18),
          hoverColor: onDock.withValues(alpha: 0.08),
          highlightColor: onDock.withValues(alpha: 0.12),
          splashColor: onDock.withValues(alpha: 0.10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: scale * pressedScale,
                duration: AppMotion.of(context, AppMotion.fast),
                curve: AppMotion.easeOut,
                child: AnimatedContainer(
                  duration: AppMotion.of(
                    context,
                    const Duration(milliseconds: 200),
                  ),
                  curve: Curves.easeOut,
                  width: isSelected ? 40 : 36,
                  height: 27,
                  decoration: BoxDecoration(
                    color: isSelected ? widget.activeFill : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: widget.activeFill.withValues(alpha: 0.40),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                              spreadRadius: -3,
                            ),
                          ]
                        : null,
                  ),
                  child: AppIcons.icon(
                    isSelected
                        ? widget.item.selectedIcon
                        : widget.item.icon,
                    size: 18,
                    color: iconColor,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: 13,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AnimatedDefaultTextStyle(
                      duration: AppMotion.of(
                        context,
                        const Duration(milliseconds: 200),
                      ),
                      curve: Curves.easeOut,
                      style: (theme.textTheme.labelSmall ?? const TextStyle())
                          .copyWith(
                            fontSize: 10.5,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: labelColor,
                            height: 1.1,
                          ),
                      child: Text(widget.item.label, maxLines: 1),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CenterAddButton extends StatefulWidget {
  const _CenterAddButton({
    required this.size,
    required this.label,
    required this.onTap,
  });

  final double size;
  final String label;
  final VoidCallback onTap;

  @override
  State<_CenterAddButton> createState() => _CenterAddButtonState();
}

class _CenterAddButtonState extends State<_CenterAddButton> {
  bool _pressed = false;

  void _onTapDown(_) => setState(() => _pressed = true);
  void _onTapUp(_) => setState(() => _pressed = false);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    // A ring of the page canvas punches the button out of the dock.
    final ringColor = theme.scaffoldBackgroundColor;
    return Semantics(
      button: true,
      label: widget.label,
      child: Tooltip(
        message: widget.label,
        child: AnimatedScale(
          scale: _pressed ? 0.92 : 1,
          duration: AppMotion.of(context, AppMotion.fast),
          curve: AppMotion.easeOut,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.coralGradient,
              border: Border.all(color: ringColor, width: 3),
              boxShadow: [
                BoxShadow(
                  color: AppColors.iris.withValues(
                    alpha: isDark ? 0.38 : 0.42,
                  ),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                  spreadRadius: -6,
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onTap,
                onTapDown: _onTapDown,
                onTapUp: _onTapUp,
                onTapCancel: () => setState(() => _pressed = false),
                customBorder: const CircleBorder(),
                hoverColor: Colors.white.withValues(alpha: 0.14),
                highlightColor: Colors.white.withValues(alpha: 0.20),
                splashColor: Colors.white.withValues(alpha: 0.16),
                child: Center(
                  child: AppIcons.add(size: 27, color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppsButton extends StatefulWidget {
  const _AppsButton({
    required this.size,
    required this.label,
    required this.selected,
    required this.background,
    required this.foreground,
    required this.borderColor,
    required this.glow,
    required this.onTap,
  });

  final double size;
  final String label;
  final bool selected;
  final Color background;
  final Color foreground;
  final Color borderColor;
  final Color? glow;
  final VoidCallback onTap;

  @override
  State<_AppsButton> createState() => _AppsButtonState();
}

class _AppsButtonState extends State<_AppsButton> {
  bool _pressed = false;

  void _onTapDown(_) => setState(() => _pressed = true);
  void _onTapUp(_) => setState(() => _pressed = false);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = BorderRadius.circular(widget.size * 0.36);
    final glow = widget.glow;
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      child: Tooltip(
        message: widget.label,
        child: AnimatedScale(
          scale: _pressed ? 0.92 : 1,
          duration: AppMotion.of(context, AppMotion.fast),
          curve: AppMotion.easeOut,
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.normal),
            curve: Curves.easeOut,
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              color: widget.background,
              borderRadius: radius,
              border: Border.all(color: widget.borderColor),
              boxShadow: [
                if (glow != null)
                  BoxShadow(
                    color: glow,
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                    spreadRadius: -6,
                  ),
                BoxShadow(
                  color: scheme.softShadow,
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                  spreadRadius: -10,
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: radius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onTap,
                onTapDown: _onTapDown,
                onTapUp: _onTapUp,
                onTapCancel: () => setState(() => _pressed = false),
                borderRadius: radius,
                hoverColor: widget.foreground.withValues(alpha: 0.10),
                highlightColor: widget.foreground.withValues(alpha: 0.14),
                splashColor: widget.foreground.withValues(alpha: 0.12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppIcons.apps(size: 20, color: widget.foreground),
                    const SizedBox(height: 2),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          widget.label,
                          maxLines: 1,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: widget.foreground,
                            height: 1.1,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
