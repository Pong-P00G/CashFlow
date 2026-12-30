import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/icons/app_icons.dart';
import '../../core/language/app_localizations.dart';
import '../../core/motion/app_motion.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../providers/workspace_providers.dart';
import '../transactions/add_transaction_sheet.dart';

/// Bottom navigation shell: Home, Activity, +, Net worth and Insights.
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _select(int branchIndex) {
    HapticFeedback.selectionClick();
    navigationShell.goBranch(
      branchIndex,
      initialLocation: branchIndex == navigationShell.currentIndex,
    );
  }

  void _add(BuildContext context) {
    HapticFeedback.mediumImpact();
    showAddTransactionSheet(context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Loads data from all API list endpoints once the user is signed in.
    ref.watch(workspaceControllerProvider);
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: _FloatingBottomBar(
        currentIndex: navigationShell.currentIndex,
        onSelected: _select,
        onAdd: () => _add(context),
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

class _FloatingBottomBar extends StatelessWidget {
  const _FloatingBottomBar({
    required this.currentIndex,
    required this.onSelected,
    required this.onAdd,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = _items(AppLocalizations.of(context));

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(
          height: 76,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                alignment: Alignment.bottomCenter,
                clipBehavior: Clip.none,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusCard,
                      ),
                      border: Border.all(color: scheme.outline),
                      boxShadow: [
                        BoxShadow(
                          color: scheme.softShadow,
                          blurRadius: 22,
                          offset: const Offset(0, 8),
                          spreadRadius: -8,
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusCard,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: SizedBox(
                        height: 64,
                        child: Row(
                          children: [
                            for (final item in items.take(2))
                              Expanded(
                                child: _NavButton(
                                  item: item,
                                  selected: currentIndex == item.branchIndex,
                                  onTap: () => onSelected(item.branchIndex),
                                ),
                              ),
                            const SizedBox(width: 68),
                            for (final item in items.skip(2))
                              Expanded(
                                child: _NavButton(
                                  item: item,
                                  selected: currentIndex == item.branchIndex,
                                  onTap: () => onSelected(item.branchIndex),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(top: 0, child: _CenterAddButton(onTap: onAdd)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatefulWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItemData item;
  final bool selected;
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
    final scheme = theme.colorScheme;
    final label = widget.item.label;
    final isSelected = widget.selected;
    final iconSize = 18.0;
    // Selected icon sits slightly larger; press pulls it back for tactile feedback.
    final scale = isSelected ? 1.06 : 1.0;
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
          borderRadius: BorderRadius.circular(16),
          hoverColor: scheme.accent.withValues(
            alpha: scheme.brightness == Brightness.dark ? 0.16 : 0.10,
          ),
          highlightColor: scheme.accent.withValues(
            alpha: scheme.brightness == Brightness.dark ? 0.22 : 0.15,
          ),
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
                    const Duration(milliseconds: 180),
                  ),
                  curve: Curves.easeOut,
                  width: 38,
                  height: 26,
                  decoration: BoxDecoration(
                    color: isSelected ? scheme.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: AppIcons.icon(
                    isSelected ? widget.item.selectedIcon : widget.item.icon,
                    size: iconSize,
                    color: isSelected
                        ? scheme.onPrimary
                        : scheme.onSurfaceVariant.withValues(alpha: 0.9),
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
                        const Duration(milliseconds: 180),
                      ),
                      curve: Curves.easeOut,
                      style: (theme.textTheme.labelSmall ?? const TextStyle())
                          .copyWith(
                            fontSize: 10.5,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? scheme.onSurface
                                : scheme.onSurfaceVariant,
                            height: 1.1,
                          ),
                      child: Text(label, maxLines: 1),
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
  const _CenterAddButton({required this.onTap});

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
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    return Tooltip(
      message: 'Add transaction',
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1,
        duration: AppMotion.of(context, AppMotion.fast),
        curve: AppMotion.easeOut,
        child: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: isDark
                ? AppColors.primaryGradientOnDark
                : AppColors.primaryGradient,
            border: Border.all(color: scheme.surface, width: 3),
            boxShadow: [
              BoxShadow(
                color: AppColors.iris.withValues(alpha: isDark ? 0.28 : 0.36),
                blurRadius: 20,
                offset: const Offset(0, 9),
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
              hoverColor: scheme.onPrimary.withValues(alpha: 0.14),
              highlightColor: scheme.onPrimary.withValues(alpha: 0.20),
              child: Icon(
                Icons.add_rounded,
                color: isDark ? scheme.onPrimary : Colors.white,
                size: 30,
                semanticLabel: 'Add transaction',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
