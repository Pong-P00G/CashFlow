import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/icons/app_icons.dart';
import '../../core/language/app_localizations.dart';
import '../../core/motion/app_motion.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../models/enums.dart';
import '../../providers/auth_providers.dart';
import '../../widgets/brand_backdrop.dart';

/// Action chosen from the app drawer. The sheet closes with one of these and
/// the shell performs the navigation once the sheet is dismissed.
sealed class AppDrawerResult {
  const AppDrawerResult();
}

/// Switches to a branch in the stateful shell route.
class AppDrawerBranch extends AppDrawerResult {
  const AppDrawerBranch(this.index);

  final int index;
}

/// Pushes a route above the shell.
class AppDrawerRoute extends AppDrawerResult {
  const AppDrawerRoute(this.path);

  final String path;
}

/// Opens the add-transaction sheet with a preset [TransactionType].
class AppDrawerQuickAdd extends AppDrawerResult {
  const AppDrawerQuickAdd(this.type);

  final TransactionType type;
}

/// Starts the sign-out confirmation flow.
class AppDrawerSignOut extends AppDrawerResult {
  const AppDrawerSignOut();
}

/// Opens the app drawer as a scrollable launcher sheet.
///
/// Resolves with the chosen [AppDrawerResult], or `null` when dismissed.
Future<AppDrawerResult?> showAppDrawer(
  BuildContext context, {
  required int currentBranch,
}) {
  HapticFeedback.selectionClick();
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;
  final duration = AppMotion.of(context, AppMotion.slow);
  return showModalBottomSheet<AppDrawerResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: isDark ? 0.66 : 0.46),
    constraints: const BoxConstraints(maxWidth: 640),
    sheetAnimationStyle: AnimationStyle(
      duration: duration,
      reverseDuration: duration,
    ),
    builder: (_) => AppDrawerSheet(currentBranch: currentBranch),
  );
}

/// Launcher content: profile header, quick actions, searchable grid of every
/// section in the app and a sign-out action.
class AppDrawerSheet extends ConsumerStatefulWidget {
  const AppDrawerSheet({super.key, required this.currentBranch});

  /// Active branch index of the shell behind the drawer.
  final int currentBranch;

  @override
  ConsumerState<AppDrawerSheet> createState() => _AppDrawerSheetState();
}

class _AppDrawerSheetState extends ConsumerState<AppDrawerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onQueryChanged);
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_onQueryChanged)
      ..dispose();
    super.dispose();
  }

  void _onQueryChanged() {
    final next = _searchController.text;
    if (next == _query) return;
    setState(() => _query = next);
  }

  void _finish(AppDrawerResult result) {
    // Branch switches click in the shell; other choices click here.
    if (result is! AppDrawerBranch) HapticFeedback.selectionClick();
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(profileProvider).value;
    final name = profile?.displayName ?? l10n.yourProfile;
    final email = profile?.email ?? l10n.managePersonalDetails;
    final initials = Formatters.initials(
      profile?.username,
      fallback: profile?.email,
    );

    final money = _moneyDestinations(l10n);
    final you = _youDestinations(l10n);
    final profileDestination = _Destination(
      id: 'profile',
      label: l10n.profile,
      asset: 'profile',
      path: '/profile',
      keywords: const ['profile', 'account', 'name', 'phone', 'email'],
    );

    final searching = _query.trim().isNotEmpty;
    final results = searching
        ? <_Destination>[
            profileDestination,
            ...money,
            ...you,
          ].where((item) => item.matches(_query)).toList(growable: false)
        : const <_Destination>[];

    final insets = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = (MediaQuery.sizeOf(context).height - insets) * 0.92;
    final radius = BorderRadius.vertical(
      top: Radius.circular(AppSpacing.radiusLg),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            borderRadius: radius,
            border: Border.all(color: scheme.outline),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Material(
              color: Colors.transparent,
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.30),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 14, 8),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.iris,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              l10n.apps,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          _CloseButton(
                            label: l10n.close,
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 2, 20, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _ProfileHero(
                              initials: initials,
                              name: name,
                              email: email,
                              tooltip: l10n.viewProfile,
                              onTap: () =>
                                  _finish(const AppDrawerRoute('/profile')),
                            ),
                            const SizedBox(height: 14),
                            _buildSearchField(context, l10n),
                            if (searching) ...[
                              const SizedBox(height: 18),
                              if (results.isEmpty)
                                _SearchEmpty(
                                  title: l10n.noAppsFound,
                                  hint: l10n.noAppsFoundHint,
                                )
                              else
                                _LauncherGrid(
                                  children: [
                                    for (final item in results)
                                      _destinationTile(item, scheme),
                                  ],
                                ),
                            ] else ...[
                              const SizedBox(height: 20),
                              _SectionLabel(l10n.quickActions),
                              const SizedBox(height: 9),
                              Row(
                                children: [
                                  Expanded(
                                    child: _QuickActionTile(
                                      key: const ValueKey(
                                        'drawer_quick_expense',
                                      ),
                                      label: l10n.addExpense,
                                      asset: 'expense',
                                      foreground: scheme.negative,
                                      background: scheme.negativeSoft,
                                      onTap: () => _finish(
                                        const AppDrawerQuickAdd(
                                          TransactionType.expense,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _QuickActionTile(
                                      key: const ValueKey(
                                        'drawer_quick_income',
                                      ),
                                      label: l10n.addIncome,
                                      asset: 'income',
                                      foreground: scheme.positive,
                                      background: scheme.positiveSoft,
                                      onTap: () => _finish(
                                        const AppDrawerQuickAdd(
                                          TransactionType.income,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _QuickActionTile(
                                      key: const ValueKey(
                                        'drawer_quick_transfer',
                                      ),
                                      label: l10n.transferAction,
                                      asset: 'transfer',
                                      foreground: scheme.accent,
                                      background: scheme.accentSoft,
                                      onTap: () => _finish(
                                        const AppDrawerQuickAdd(
                                          TransactionType.transfer,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 22),
                              _SectionLabel(l10n.moneySection),
                              const SizedBox(height: 9),
                              _LauncherGrid(
                                children: [
                                  for (final item in money)
                                    _destinationTile(item, scheme),
                                ],
                              ),
                              const SizedBox(height: 22),
                              _SectionLabel(l10n.youSection),
                              const SizedBox(height: 9),
                              _LauncherGrid(
                                children: [
                                  for (final item in you)
                                    _destinationTile(item, scheme),
                                ],
                              ),
                              const SizedBox(height: 22),
                              _SignOutButton(
                                label: l10n.signOut,
                                onTap: () =>
                                    _finish(const AppDrawerSignOut()),
                              ),
                              const SizedBox(height: 14),
                              Center(
                                child: Text(
                                  l10n.footer,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant.withValues(
                                      alpha: 0.75,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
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

  Widget _destinationTile(_Destination destination, ColorScheme scheme) {
    final active =
        destination.branchIndex != null &&
        destination.branchIndex == widget.currentBranch;
    return _LauncherTile(
      key: ValueKey('drawer_destination_${destination.id}'),
      label: destination.label,
      asset: destination.asset,
      active: active,
      onTap: () {
        final branchIndex = destination.branchIndex;
        if (branchIndex != null) {
          _finish(AppDrawerBranch(branchIndex));
        } else {
          _finish(AppDrawerRoute(destination.path!));
        }
      },
    );
  }

  Widget _buildSearchField(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      height: 50,
      padding: const EdgeInsets.only(left: 14, right: 6),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outline),
      ),
      child: Row(
        children: [
          AppIcons.search(size: 19, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
              cursorColor: scheme.accent,
              cursorHeight: 18,
              decoration: InputDecoration(
                isDense: true,
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: l10n.searchApps,
                hintStyle: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.78),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ),
          if (_query.isNotEmpty)
            Semantics(
              button: true,
              label: l10n.clearSearch,
              child: InkResponse(
                key: const ValueKey('drawer_clear_search'),
                onTap: () {
                  _searchController.clear();
                  FocusScope.of(context).unfocus();
                },
                radius: 18,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: AppIcons.close(
                    size: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            const SizedBox(width: 8),
        ],
      ),
    );
  }
}

/// A single drawer destination. Provide either a [branchIndex] or a [path].
class _Destination {
  const _Destination({
    required this.id,
    required this.label,
    required this.asset,
    this.branchIndex,
    this.path,
    this.keywords = const [],
  }) : assert(branchIndex != null || path != null);

  final String id;
  final String label;
  final String asset;
  final int? branchIndex;
  final String? path;
  final List<String> keywords;

  bool matches(String rawQuery) {
    final query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) return true;
    if (label.toLowerCase().contains(query)) return true;
    for (final keyword in keywords) {
      if (keyword.contains(query)) return true;
    }
    return false;
  }
}

List<_Destination> _moneyDestinations(AppLocalizations l10n) {
  return [
    _Destination(
      id: 'accounts',
      label: l10n.accounts,
      asset: 'account',
      path: '/accounts',
      keywords: const ['accounts', 'wallets', 'bank', 'balance', 'cards'],
    ),
    _Destination(
      id: 'transactions',
      label: l10n.transactions,
      asset: 'transactions',
      branchIndex: 1,
      keywords: const [
        'activity',
        'transactions',
        'history',
        'spending',
        'expenses',
        'income',
      ],
    ),
    _Destination(
      id: 'budgets',
      label: l10n.budgets,
      asset: 'plan',
      branchIndex: 2,
      keywords: const [
        'budgets',
        'plan',
        'goals',
        'savings',
        'limits',
        'spending',
      ],
    ),
    _Destination(
      id: 'net_worth',
      label: l10n.netWorth,
      asset: 'netWorth',
      branchIndex: 4,
      keywords: const ['net worth', 'assets', 'liabilities', 'balance'],
    ),
    _Destination(
      id: 'insights',
      label: l10n.insights,
      asset: 'reports',
      branchIndex: 3,
      keywords: const ['insights', 'reports', 'analytics', 'charts', 'trends'],
    ),
    _Destination(
      id: 'upcoming',
      label: l10n.upcoming,
      asset: 'calendar',
      path: '/upcoming',
      keywords: const ['upcoming', 'bills', 'recurring', 'reminders', 'due'],
    ),
    _Destination(
      id: 'payments',
      label: l10n.payments,
      asset: 'receipt',
      path: '/payments',
      keywords: const ['payments', 'history', 'receipts', 'bills'],
    ),
    _Destination(
      id: 'categories',
      label: l10n.categories,
      asset: 'category',
      path: '/categories',
      keywords: const ['categories', 'tags', 'organize'],
    ),
    _Destination(
      id: 'merchants',
      label: l10n.merchants,
      asset: 'store',
      path: '/merchants',
      keywords: const ['merchants', 'stores', 'shops', 'vendors'],
    ),
  ];
}

List<_Destination> _youDestinations(AppLocalizations l10n) {
  return [
    _Destination(
      id: 'settings',
      label: l10n.settings,
      asset: 'settings',
      path: '/settings',
      keywords: const ['settings', 'preferences', 'account', 'sign out'],
    ),
    _Destination(
      id: 'notifications',
      label: l10n.notifications,
      asset: 'bell',
      path: '/notifications',
      keywords: const ['notifications', 'alerts', 'reminders'],
    ),
    _Destination(
      id: 'devices',
      label: l10n.devices,
      asset: 'shield',
      path: '/settings/devices',
      keywords: const ['devices', 'security', 'sessions', 'privacy'],
    ),
    _Destination(
      id: 'appearance',
      label: l10n.appearance,
      asset: 'palette',
      path: '/settings/theme',
      keywords: const [
        'appearance',
        'theme',
        'dark mode',
        'light mode',
        'reduce motion',
        'contrast',
      ],
    ),
    _Destination(
      id: 'currency',
      label: l10n.currency,
      asset: 'wallet',
      path: '/settings/currency',
      keywords: const ['currency', 'money', 'symbol', 'usd', 'riel'],
    ),
    _Destination(
      id: 'language',
      label: l10n.language,
      asset: 'language',
      path: '/settings/language',
      keywords: const ['language', 'english', 'khmer', 'locale'],
    ),
  ];
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: Material(
          color: scheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
            side: BorderSide(color: scheme.outline),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 38,
              height: 38,
              child: Center(
                child: AppIcons.close(size: 16, color: scheme.onSurface),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.initials,
    required this.name,
    required this.email,
    required this.tooltip,
    required this.onTap,
  });

  final String initials;
  final String name;
  final String email;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = BorderRadius.circular(24);
    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: scheme.softShadow,
            blurRadius: 22,
            offset: const Offset(0, 10),
            spreadRadius: -8,
          ),
        ],
      ),
      child: HeroBackdrop(
        gradient: AppColors.heroGradient,
        borderRadius: radius,
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            hoverColor: Colors.white.withValues(alpha: 0.08),
            highlightColor: Colors.white.withValues(alpha: 0.06),
            splashColor: Colors.white.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Text(
                      initials,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          email,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: AppIcons.chevronRight(
                      size: 14,
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(message: tooltip, child: card),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Text(
        label.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatefulWidget {
  const _QuickActionTile({
    super.key,
    required this.label,
    required this.asset,
    required this.foreground,
    required this.background,
    required this.onTap,
  });

  final String label;
  final String asset;
  final Color foreground;
  final Color background;
  final VoidCallback onTap;

  @override
  State<_QuickActionTile> createState() => _QuickActionTileState();
}

class _QuickActionTileState extends State<_QuickActionTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = BorderRadius.circular(18);
    return Semantics(
      button: true,
      label: widget.label,
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1,
        duration: AppMotion.of(context, AppMotion.fast),
        curve: AppMotion.easeOut,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: radius,
            border: Border.all(color: scheme.outline),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) => setState(() => _pressed = false),
              onTapCancel: () => setState(() => _pressed = false),
              borderRadius: radius,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 11,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: widget.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: AppIcons.icon(
                        widget.asset,
                        size: 18,
                        color: widget.foreground,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 15,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          widget.label,
                          maxLines: 1,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                            height: 1.15,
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

class _LauncherGrid extends StatelessWidget {
  const _LauncherGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: 90,
      ),
      children: children,
    );
  }
}

class _LauncherTile extends StatefulWidget {
  const _LauncherTile({
    super.key,
    required this.label,
    required this.asset,
    required this.active,
    required this.onTap,
  });

  final String label;
  final String asset;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_LauncherTile> createState() => _LauncherTileState();
}

class _LauncherTileState extends State<_LauncherTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final active = widget.active;
    final radius = BorderRadius.circular(20);
    final tileColor = active ? scheme.primary : scheme.surface;
    final ink = active ? scheme.onPrimary : scheme.onSurface;
    final iconBox = active
        ? scheme.onPrimary.withValues(alpha: 0.14)
        : scheme.surfaceContainerLow;
    final borderColor = active ? scheme.primary : scheme.outline;

    return Semantics(
      button: true,
      selected: active,
      label: widget.label,
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1,
        duration: AppMotion.of(context, AppMotion.fast),
        curve: AppMotion.easeOut,
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.normal),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: tileColor,
            borderRadius: radius,
            border: Border.all(color: borderColor),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) => setState(() => _pressed = false),
              onTapCancel: () => setState(() => _pressed = false),
              borderRadius: radius,
              hoverColor: ink.withValues(alpha: 0.06),
              highlightColor: ink.withValues(alpha: 0.08),
              splashColor: ink.withValues(alpha: 0.08),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: iconBox,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: AppIcons.icon(
                            widget.asset,
                            size: 21,
                            color: active
                                ? scheme.onPrimary
                                : scheme.onSurface,
                          ),
                        ),
                        if (active)
                          Positioned(
                            top: -2,
                            right: -2,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: AppColors.iris,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: scheme.primary,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Center(
                        child: Text(
                          widget.label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            fontWeight: active
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: ink,
                            height: 1.15,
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

class _SignOutButton extends StatelessWidget {
  const _SignOutButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = BorderRadius.circular(16);
    return Semantics(
      button: true,
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.negativeSoft,
          borderRadius: radius,
          border: Border.all(
            color: scheme.negative.withValues(alpha: 0.22),
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              child: Row(
                children: [
                  AppIcons.logout(size: 18, color: scheme.negative),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: scheme.negative,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  AppIcons.chevronRight(size: 14, color: scheme.negative),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchEmpty extends StatelessWidget {
  const _SearchEmpty({required this.title, required this.hint});

  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.accentSoft,
              shape: BoxShape.circle,
            ),
            child: AppIcons.search(size: 26, color: scheme.accent),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hint,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
