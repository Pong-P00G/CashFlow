import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/icons/app_icons.dart';
import '../../core/motion/app_motion.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../models/account.dart';
import '../../providers/auth_providers.dart';
import '../../providers/finance_providers.dart';
import '../../providers/report_providers.dart';
import '../../providers/settings_providers.dart';
import '../../providers/workspace_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/brand_backdrop.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_header.dart';
import '../../widgets/transaction_tile.dart';

/// Home dashboard: a midnight-to-electric-blue balance hero with quick add
/// actions, followed by an overlapping rounded sheet with accounts, a monthly
/// insight and recent transactions.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final totalBalance = ref.watch(totalBalanceProvider);
    final settings = ref.watch(settingsControllerProvider);
    final currentMonthSummary = ref.watch(currentMonthSummaryProvider);
    final sortedTransactions = ref.watch(sortedTransactionsProvider);
    final accounts =
        ref.watch(accountsControllerProvider).value ?? const <Account>[];
    final accountBalances = ref.watch(accountBalancesProvider);
    final profile = ref.watch(profileProvider).value;
    final recent = sortedTransactions.take(5).toList();
    final now = DateTime.now();

    final displayName = profile?.displayName ?? 'there';
    final initials = Formatters.initials(
      profile?.username,
      fallback: profile?.email,
    );

    Future<void> refresh() async {
      await Future.wait([
        ref.read(accountsControllerProvider.notifier).refresh(),
        ref.read(transactionsControllerProvider.notifier).refresh(),
        ref.read(workspaceControllerProvider.notifier).refresh(),
      ]);
    }

    return Scaffold(
      body: SingleChildScrollView(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HeroBackdrop(
              gradient: AppColors.heroGradient,
              child: _HomeHero(
                greeting: _greeting(now),
                name: displayName,
                initials: initials,
                monthLabel: '${Formatters.shortMonth(now)} ${now.year}',
                totalBalance: totalBalance,
                summary: currentMonthSummary,
                currency: settings.currencyCode,
                onProfile: () => context.push('/profile'),
                onSettings: () => context.push('/settings'),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -30),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(34),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.softShadow,
                      blurRadius: 26,
                      offset: const Offset(0, -10),
                      spreadRadius: -12,
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _AccountsPreview(
                      accounts: accounts,
                      balances: accountBalances,
                      currency: settings.currencyCode,
                    ),
                    const SizedBox(height: 22),
                    _InsightBanner(
                      summary: currentMonthSummary,
                      currency: settings.currencyCode,
                      onTap: () => context.go('/reports'),
                    ),
                    const SizedBox(height: 24),
                    const SectionHeader(title: 'Quick actions'),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _QuickAction(
                            icon: Icons.add_rounded,
                            label: 'Add transaction',
                            color: scheme.primary,
                            background: scheme.primarySoft,
                            onTap: () => context.push('/transactions/add'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickAction(
                            icon: Icons.account_balance_wallet_rounded,
                            label: 'Accounts',
                            color: AppColors.coral,
                            background: scheme.negativeSoft,
                            onTap: () => context.push('/accounts'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickAction(
                            icon: Icons.category_rounded,
                            label: 'Categories',
                            color: AppColors.amber,
                            background: scheme.warningSoft,
                            onTap: () => context.push('/categories'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    SectionHeader(
                      title: 'Recent transactions',
                      actionLabel: 'See all',
                      onAction: () => context.go('/transactions'),
                    ),
                    const SizedBox(height: 12),
                    if (recent.isEmpty)
                      EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'No transactions yet',
                        message:
                            'Add your first income or expense to get started.',
                        actionLabel: 'Add transaction',
                        onAction: () => context.push('/transactions/add'),
                      )
                    else
                      for (final transaction in recent)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: TransactionTile(
                            transaction: transaction,
                            onTap: () =>
                                context.push('/transactions/${transaction.id}'),
                          ),
                        ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _greeting(DateTime now) {
    final hour = now.hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({
    required this.greeting,
    required this.name,
    required this.initials,
    required this.monthLabel,
    required this.totalBalance,
    required this.accountCount,
    required this.currency,
    required this.onProfile,
    required this.onSearch,
    required this.onSettings,
    required this.onAddIncome,
    required this.onAddExpense,
    required this.onCategories,
    required this.onCopyBalance,
  });

  final String greeting;
  final String name;
  final String initials;
  final String monthLabel;
  final double totalBalance;
  final int accountCount;
  final String currency;
  final VoidCallback onProfile;
  final VoidCallback onSearch;
  final VoidCallback onSettings;
  final VoidCallback onAddIncome;
  final VoidCallback onAddExpense;
  final VoidCallback onCategories;
  final VoidCallback onCopyBalance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 360;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, compact ? 52 : 58),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Material(
                      color: Colors.white.withValues(alpha: 0.16),
                      shape: CircleBorder(
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.34),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onProfile,
                        child: SizedBox(
                          width: 42,
                          height: 42,
                          child: Center(
                            child: Text(
                              initials,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            greeting,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.72),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 1),
                          Text(
                            name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _HeroIconButton(
                      icon: AppIcons.settings(size: 20, color: Colors.white),
                      tooltip: 'Settings',
                      onTap: onSettings,
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 12,
                        color: Colors.white.withValues(alpha: 0.86),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        monthLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _HeroIconButton(
                  icon: Icons.settings_rounded,
                  tooltip: 'Settings',
                  onTap: onSettings,
                ),
              ],
            ),
            const SizedBox(height: 28),
            Text(
              'Total balance',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.78),
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                Formatters.money(totalBalance, currency: currency),
                style: theme.textTheme.displaySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: _HeroStat(
                    label: 'Income',
                    amount: summary.income,
                    currency: currency,
                    icon: Icons.south_west_rounded,
                    iconColor: const Color(0xFF0A7F5B),
                    iconBackground: const Color(0xFFA9F0DA),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _HeroStat(
                    label: 'Expense',
                    amount: summary.expense,
                    currency: currency,
                    icon: Icons.north_east_rounded,
                    iconColor: const Color(0xFFB13A22),
                    iconBackground: const Color(0xFFFFD3C8),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroIconButton extends StatelessWidget {
  const _HeroIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final Widget icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.14),
        shape: CircleBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.24)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: icon,
          ),
        ),
      ),
    );
  }
}

class _HeroActionPill extends StatelessWidget {
  const _HeroActionPill({
    required this.label,
    required this.amount,
    required this.currency,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
  });

  final String label;
  final double amount;
  final String currency;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000).withValues(alpha: 0.26),
            blurRadius: 16,
            offset: const Offset(0, 8),
            spreadRadius: -6,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconBackground,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.76),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    )
  }
}

class _HeroCircleAction extends StatelessWidget {
  const _HeroCircleAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.15),
        shape: CircleBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(
              icon,
              color: Colors.white,
              size: 21,
              semanticLabel: tooltip,
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountsPreview extends StatelessWidget {
  const _AccountsPreview({
    required this.accounts,
    required this.balances,
    required this.currency,
  });

  final List<Account> accounts;
  final Map<int, double> balances;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (accounts.isEmpty) {
      return AppCard(
        onTap: () => context.push('/accounts'),
        borderRadius: BorderRadius.circular(22),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CategoryBadge(
              iconData: Icons.account_balance_wallet_rounded,
              colorHex: AppColors.toHex(scheme.primary),
              size: 42,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add your first account',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Track balances for wallets, banks and cards.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            AppIcons.add(color: scheme.primary, size: 20),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'My accounts',
          actionLabel: 'See all',
          onAction: () => context.push('/accounts'),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 104,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: const EdgeInsets.only(bottom: 4),
            itemCount: accounts.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final account = accounts[index];
              final balance =
                  balances[account.accountId] ?? account.openingBalance;
              return SizedBox(
                width: 152,
                child: AppCard(
                  borderRadius: BorderRadius.circular(20),
                  padding: const EdgeInsets.all(13),
                  onTap: () => context.push('/accounts'),
                  shadow: [
                    BoxShadow(
                      color: scheme.softShadow,
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                      spreadRadius: -10,
                    ),
                  ],
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CategoryBadge(
                            iconData: account.accountType.icon,
                            colorHex: account.color,
                            size: 32,
                          ),
                          const Spacer(),
                          Icon(
                            Icons.arrow_outward_rounded,
                            size: 16,
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: 0.65,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        account.accountName,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          Formatters.money(
                            balance,
                            currency: account.currencyCode,
                          ),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTypography.tabularFigures,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _InsightBanner extends StatelessWidget {
  const _InsightBanner({
    required this.summary,
    required this.currency,
    required this.onTap,
  });

  final MonthSummary summary;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final hasActivity = summary.income > 0 || summary.expense > 0;
    final net = summary.net;
    final savingsRate = summary.income > 0
        ? (net / summary.income).clamp(0.0, 1.0)
        : 0.0;

    final title = !hasActivity
        ? 'A fresh month starts here'
        : net >= 0
        ? 'You kept ${Formatters.percent(savingsRate)} of your income'
        : 'Spending is ahead of income';
    final subtitle = !hasActivity
        ? 'Add a transaction to unlock your monthly insight.'
        : net >= 0
        ? '${Formatters.money(net, currency: currency)} left after expenses this month.'
        : 'Expenses are ${Formatters.money(-net, currency: currency)} above income this month.';
    final badge = !hasActivity
        ? 'New month'
        : net >= 0
        ? '${Formatters.percent(savingsRate)} saved'
        : 'Over budget';
    final badgeIcon = !hasActivity
        ? Icons.auto_awesome_rounded
        : net >= 0
        ? Icons.trending_up_rounded
        : Icons.trending_down_rounded;

    final accent = isDark ? AppColors.irisBright : AppColors.iris;
    final radius = BorderRadius.circular(24);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF2E2118), Color(0xFF1E1914)]
              : const [Color(0xFFFBEDE4), Color(0xFFFFFBF7)],
        ),
        borderRadius: radius,
        border: Border.all(
          color: scheme.primary.withValues(alpha: isDark ? 0.30 : 0.14),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8A4A22).withValues(alpha: isDark ? 0.0 : 0.08),
            blurRadius: 20,
            offset: const Offset(0, 10),
            spreadRadius: -12,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: AppColors.coralGradient,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.iris.withValues(alpha: 0.30),
                        blurRadius: 14,
                        offset: const Offset(0, 7),
                        spreadRadius: -5,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.insights_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'MONTHLY INSIGHT',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: accent,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                                fontSize: 10,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : Colors.white.withValues(alpha: 0.82),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: scheme.primary.withValues(
                                  alpha: isDark ? 0.24 : 0.12,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(badgeIcon, size: 12, color: accent),
                                const SizedBox(width: 4),
                                Text(
                                  badge,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: accent,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: accent,
                    size: 17,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
      shadow: [
        BoxShadow(
          color: theme.colorScheme.softShadow,
          blurRadius: 16,
          offset: const Offset(0, 8),
          spreadRadius: -11,
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 9),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
