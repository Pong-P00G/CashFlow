import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/icons/app_icons.dart';
import '../../core/motion/app_motion.dart';
import '../../core/theme/app_colors.dart';
import '../transactions/add_transaction_sheet.dart';

/// Bottom navigation shell with five tabs and a raised center add button.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _select(int index) {
    HapticFeedback.selectionClick();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  void _add(BuildContext context) {
    HapticFeedback.mediumImpact();
    showAddTransactionSheet(context);
  }

  @override
  Widget build(BuildContext context) {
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
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.compactLabel,
  });

  /// Asset name (without extension) resolved through [AppIcons].
  final String icon;
  final String selectedIcon;
  final String label;

  /// Shorter label shown on narrow phones so it never scales below a
  /// comfortable reading size.
  final String? compactLabel;
}

const _items = <_NavItemData>[
  _NavItemData(
    icon: 'home',
    selectedIcon: 'home',
    label: 'Home',
  ),
  _NavItemData(
    icon: 'reports',
    selectedIcon: 'reports',
    label: 'Reports',
  ),
  _NavItemData(
    icon: 'plan',
    selectedIcon: 'plan',
    label: 'Plan',
  ),
  _NavItemData(
    icon: 'transactions',
    selectedIcon: 'transactions',
    label: 'Transactions',
    compactLabel: 'Activity',
  ),
];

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

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: SizedBox(
          height: 78,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Keep a readable label on compact phones by switching the long
              // "Transactions" tab to its shorter label.
              final compact = constraints.maxWidth < 330;
              return Stack(
                alignment: Alignment.bottomCenter,
                clipBehavior: Clip.none,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: 0.8),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: scheme.softShadow,
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                          spreadRadius: -6,
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(26),
                      clipBehavior: Clip.antiAlias,
                      child: SizedBox(
                        height: 64,
                        child: Row(
                          children: [
                            Expanded(
                              child: _NavButton(
                                item: _items[0],
                                compact: compact,
                                selected: currentIndex == 0,
                                onTap: () => onSelected(0),
                              ),
                            ),
                            Expanded(
                              child: _NavButton(
                                item: _items[1],
                                compact: compact,
                                selected: currentIndex == 1,
                                onTap: () => onSelected(1),
                              ),
                            ),
                            const SizedBox(width: 68),
                            Expanded(
                              child: _NavButton(
                                item: _items[2],
                                compact: compact,
                                selected: currentIndex == 2,
                                onTap: () => onSelected(2),
                              ),
                            ),
                            Expanded(
                              child: _NavButton(
                                item: _items[3],
                                compact: compact,
                                selected: currentIndex == 3,
                                onTap: () => onSelected(3),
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
    required this.compact,
    required this.selected,
    required this.onTap,
  });

  final _NavItemData item;
  final bool compact;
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
    final label = widget.compact
        ? (widget.item.compactLabel ?? widget.item.label)
        : widget.item.label;
    final isSelected = widget.selected;
    final iconSize = 20.0;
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
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: AppMotion.of(context, const Duration(milliseconds: 180)),
                curve: Curves.easeOut,
                width: 36,
                height: 26,
                decoration: BoxDecoration(
                  color: isSelected ? scheme.primarySoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Transform.scale(
                  scale: scale * pressedScale,
                  child: AppIcons.icon(
                    isSelected ? widget.item.selectedIcon : widget.item.icon,
                    size: iconSize,
                    color: isSelected
                        ? scheme.primary
                        : scheme.onSurfaceVariant.withValues(alpha: 0.9),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 13,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AnimatedDefaultTextStyle(
                      duration: AppMotion.of(context, const Duration(milliseconds: 180)),
                      curve: Curves.easeOut,
                      style: (theme.textTheme.labelSmall ?? const TextStyle())
                          .copyWith(
                        fontSize: 10.5,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                        height: 1.1,
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                      ),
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
    final scale = _pressed ? 0.90 : 1.0;
    return Tooltip(
      message: 'Add transaction',
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: () => setState(() => _pressed = false),
        child: Transform.scale(
          scale: scale,
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.primaryGradient,
              border: Border.all(color: scheme.surface, width: 3),
              boxShadow: [
                BoxShadow(
                  color: AppColors.iris.withValues(alpha: 0.36),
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
              child: AppIcons.add(
                size: 30,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
