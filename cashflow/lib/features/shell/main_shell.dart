import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../transactions/add_transaction_sheet.dart';

/// Bottom navigation shell with five tabs and a raised center add button.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _select(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: _FloatingBottomBar(
        currentIndex: navigationShell.currentIndex,
        onSelected: _select,
        onAdd: () => showAddTransactionSheet(context),
      ),
    );
  }
}

class _NavItemData {
  const _NavItemData({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

const _items = <_NavItemData>[
  _NavItemData(
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
    label: 'Home',
  ),
  _NavItemData(
    icon: Icons.insights_outlined,
    selectedIcon: Icons.insights_rounded,
    label: 'Reports',
  ),
  _NavItemData(
    icon: Icons.flag_outlined,
    selectedIcon: Icons.flag_rounded,
    label: 'Plan',
  ),
  _NavItemData(
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long_rounded,
    label: 'Transactions',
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
          child: Stack(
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
                            selected: currentIndex == 0,
                            onTap: () => onSelected(0),
                          ),
                        ),
                        Expanded(
                          child: _NavButton(
                            item: _items[1],
                            selected: currentIndex == 1,
                            onTap: () => onSelected(1),
                          ),
                        ),
                        const SizedBox(width: 68),
                        Expanded(
                          child: _NavButton(
                            item: _items[2],
                            selected: currentIndex == 2,
                            onTap: () => onSelected(2),
                          ),
                        ),
                        Expanded(
                          child: _NavButton(
                            item: _items[3],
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
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItemData item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                width: 36,
                height: 26,
                decoration: BoxDecoration(
                  color: selected ? scheme.primarySoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 20,
                  color: selected
                      ? scheme.primary
                      : scheme.onSurfaceVariant.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 13,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      item.label,
                      maxLines: 1,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                        height: 1.1,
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

class _CenterAddButton extends StatelessWidget {
  const _CenterAddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: 'Add transaction',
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
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: const Icon(
              Icons.add_rounded,
              color: Colors.white,
              size: 30,
              semanticLabel: 'Add transaction',
            ),
          ),
        ),
      ),
    );
  }
}
