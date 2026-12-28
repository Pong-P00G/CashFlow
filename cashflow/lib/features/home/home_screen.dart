import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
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
import '../../widgets/app_card.dart';
import '../../widgets/brand_backdrop.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_header.dart';
import '../../widgets/transaction_tile.dart';

/// Home dashboard: gradient balance hero, accounts preview, insight banner,
/// quick actions and recent transactions inside an overlapping rounded sheet.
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
                    )
                        .animate()
                        .fadeIn(
                          duration: AppMotion.normal,
                          delay: AppMotion.stagger(0),
                        )
                        .slideY(
                          begin: 0.25,
                          duration: AppMotion.normal,
                          delay: AppMotion.stagger(0),
                          curve: Curves.easeOut,
                        ),
                    const SizedBox(height: 22),
                    _InsightBanner(
                      summary: currentMonthSummary,
                      currency: settings.currencyCode,
                      onTap: () => context.go('/reports'),
                    )
                        .animate()
                        .fadeIn(
                          duration: AppMotion.normal,
                          delay: AppMotion.stagger(1),
                        )
                        .slideY(
                          begin: 0.25,
                          duration: AppMotion.normal,
                          delay: AppMotion.stagger(1),
                          curve: Curves.easeOut,
                        ),
                    const SizedBox(height: 24),
                    const SectionHeader(title: 'Quick actions'),
                    const SizedBox(height: 12),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _QuickAction(
                              icon: AppIcons.add(
                                color: scheme.primary,
                                size: 22,
                              ),
                              label: 'Add transaction',
                              color: scheme.primary,
                              background: scheme.primarySoft,
                              onTap: () => context.push('/transactions/add'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickAction(
                              icon: AppIcons.wallet(
                                color: AppColors.coral,
                                size: 22,
                              ),
                              label: 'Accounts',
                              color: AppColors.coral,
                              background: scheme.negativeSoft,
                              onTap: () => context.push('/accounts'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickAction(
                              icon: AppIcons.category(
                                color: AppColors.amber,
                                size: 22,
                              ),
                              label: 'Categories',
                              color: AppColors.amber,
                              background: scheme.warningSoft,
                              onTap: () => context.push('/categories'),
                            ),
                          ),
                        ],
                      ),
                    )
                        .animate()
                        .fadeIn(
                          duration: AppMotion.normal,
                          delay: AppMotion.stagger(2),
                        )
                        .slideY(
                          begin: 0.25,
                          duration: AppMotion.normal,
                          delay: AppMotion.stagger(2),
                          curve: Curves.easeOut,
                        ),
                    const SizedBox(height: 26),
                    SectionHeader(
                      title: 'Recent transactions',
                      actionLabel: 'See all',
                      onAction: () => context.go('/transactions'),
                    )
                        .animate()
                        .fadeIn(
                          duration: AppMotion.normal,
                          delay: AppMotion.stagger(3),
                        ),
                    const SizedBox(height: 12),
                    if (recent.isEmpty)
                      EmptyState(
                        icon: AppIcons.transactions(
                          size: 34,
                          color: scheme.primary,
                        ),
                        title: 'No transactions yet',
                        message:
                            'Add your first income or expense to get started.',
                        actionLabel: 'Add transaction',
                        onAction: () => context.push('/transactions/add'),
                      )
                          .animate()
                          .fadeIn(
                            duration: AppMotion.normal,
                            delay: AppMotion.stagger(4),
                          )
                          .slideY(
                            begin: 0.25,
                            duration: AppMotion.normal,
                            delay: AppMotion.stagger(4),
                            curve: Curves.easeOut,
                          )
                    else
                      for (var i = 0; i < recent.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: TransactionTile(
                            transaction: recent[i],
                            onTap: () =>
                                context.push('/transactions/${recent[i].id}'),
                          ),
                        )
                          .animate()
                          .fadeIn(
                            duration: AppMotion.normal,
                            delay: AppMotion.stagger(i + 4),
                          )
                          .slideY(
                            begin: 0.25,
                            duration: AppMotion.normal,
                            delay: AppMotion.stagger(i + 4),
                            curve: Curves.easeOut,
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
    required this.summary,
    required this.currency,
    required this.onProfile,
    required this.onSettings,
  });

  final String greeting;
  final String name;
  final String initials;
  final String monthLabel;
  final double totalBalance;
  final MonthSummary summary;
  final String currency;
  final VoidCallback onProfile;
  final VoidCallback onSettings;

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
                              color: Colors.white.withValues(alpha: 0.76),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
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
                SizedBox(height: compact ? 22 : 28),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Total balance',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.78),
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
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
                  ],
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
                SizedBox(height: compact ? 18 : 22),
                Row(
                  children: [
                    Expanded(
                      child: _HeroStat(
                        label: 'Income',
                        amount: summary.income,
                        currency: currency,
                        compact: compact,
                        icon: AppIcons.income(
                          size: compact ? 16 : 18,
                          color: const Color(0xFF0A7F5B),
                        ),
                        iconBackground: const Color(0xFFA9F0DA),
                      ),
                    ),
                    SizedBox(width: compact ? 8 : 12),
                    Expanded(
                      child: _HeroStat(
                        label: 'Expense',
                        amount: summary.expense,
                        currency: currency,
                        compact: compact,
                        icon: AppIcons.expense(
                          size: compact ? 16 : 18,
                          color: const Color(0xFFB13A22),
                        ),
                        iconBackground: const Color(0xFFFFD3C8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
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
        color: Colors.white.withValues(alpha: 0.15),
        shape: CircleBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.26)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: icon,
          ),
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.label,
    required this.amount,
    required this.currency,
    required this.compact,
    required this.icon,
    required this.iconBackground,
  });

  final String label;
  final double amount;
  final String currency;
  final bool compact;
  final Widget icon;
  final Color iconBackground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final iconSize = compact ? 30.0 : 34.0;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 12,
        vertical: compact ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Container(
            width: iconSize,
            height: iconSize,
            decoration: BoxDecoration(
              color: iconBackground,
              shape: BoxShape.circle,
            ),
            child: icon,
          ),
          SizedBox(width: compact ? 7 : 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.76),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Formatters.money(amount, currency: currency),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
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
        borderRadius: BorderRadius.circular(20),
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
                    style: theme.textTheme.titleSmall,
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
        LayoutBuilder(
          builder: (context, constraints) {
            // On compact phones fit two full cards instead of clipping one.
            final cardWidth = constraints.maxWidth < 350
                ? (constraints.maxWidth - 10) / 2
                : 156.0;
            return SizedBox(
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
                    width: cardWidth,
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
            );
          },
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

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1C1738), Color(0xFF2C2469)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2C2469).withValues(alpha: 0.26),
            blurRadius: 24,
            offset: const Offset(0, 12),
            spreadRadius: -10,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 17, 16, 17),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.amberBright,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            'MONTHLY INSIGHT',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.amberBright,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.68),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 20,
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

  final Widget icon;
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
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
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
            child: icon,
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 28,
            child: Center(
              child: Text(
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
            ),
          ),
        ],
      ),
    );
  }
}
