import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/icons/app_icons.dart';
import '../../core/motion/app_motion.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../models/account.dart';
import '../../models/enums.dart';
import '../../models/workspace.dart';
import '../../providers/auth_providers.dart';
import '../../providers/finance_providers.dart';
import '../../providers/report_providers.dart';
import '../../providers/settings_providers.dart';
import '../../providers/upcoming_providers.dart';
import '../../providers/workspace_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/brand_backdrop.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_header.dart';
import '../../widgets/staggered_entrance.dart';
import '../../widgets/transaction_tile.dart';
import '../transactions/add_transaction_sheet.dart';

/// Home dashboard: balance hero, accounts, monthly insight, quick actions,
/// upcoming bills and recent transactions.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _hideBalances = false;

  Future<void> _refresh() async {
    await Future.wait([
      ref.read(accountsControllerProvider.notifier).refresh(),
      ref.read(transactionsControllerProvider.notifier).refresh(),
      ref.read(workspaceControllerProvider.notifier).refresh(),
      ref.read(billsControllerProvider.notifier).refresh(),
      ref.read(recurringControllerProvider.notifier).refresh(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final totalBalance = ref.watch(totalBalanceProvider);
    final settings = ref.watch(settingsControllerProvider);
    final currentMonthSummary = ref.watch(currentMonthSummaryProvider);
    final sortedTransactions = ref.watch(sortedTransactionsProvider);
    final accounts =
        ref.watch(accountsControllerProvider).value ?? const <Account>[];
    final accountBalances = ref.watch(accountBalancesProvider);
    final bills =
        ref.watch(billsControllerProvider).value ?? const <BillRecord>[];
    final reminders = ref.watch(dueRemindersProvider);
    final profile = ref.watch(profileProvider).value;
    final recent = sortedTransactions.take(5).toList();
    final now = DateTime.now();
    final displayName = profile?.displayName ?? 'there';
    final initials = Formatters.initials(
      profile?.username,
      fallback: profile?.email,
    );
    final upcoming = _upcomingBills(bills, now).take(3).toList();

    String money(double amount) => _hideBalances
        ? '••••••'
        : Formatters.money(amount, currency: settings.currencyCode);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HeroBackdrop(
                gradient: AppColors.heroGradient,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: _HomeHero(
                      greeting: _greeting(now),
                      name: displayName,
                      initials: initials,
                      monthLabel: '${Formatters.shortMonth(now)} ${now.year}',
                      totalBalanceLabel: money(totalBalance),
                      incomeLabel: money(currentMonthSummary.income),
                      expenseLabel: money(currentMonthSummary.expense),
                      hidden: _hideBalances,
                      onProfile: () => context.push('/profile'),
                      onSettings: () => context.push('/settings'),
                      onTogglePrivacy: () =>
                          setState(() => _hideBalances = !_hideBalances),
                    ),
                  ),
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -30),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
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
                            hideBalances: _hideBalances,
                          ),
                          if (reminders.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            _ReminderBanner(
                              reminders: reminders,
                              hideBalances: _hideBalances,
                              onTap: () => context.push('/upcoming'),
                            ),
                          ],
                          const SizedBox(height: 22),
                          _InsightBanner(
                            summary: currentMonthSummary,
                            currency: settings.currencyCode,
                            onTap: () => context.go('/reports'),
                          ),
                          if (upcoming.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            SectionHeader(
                              title: 'Coming up',
                              actionLabel: 'View all',
                              onAction: () => context.push('/upcoming'),
                            ),
                            const SizedBox(height: 12),
                            _UpcomingPreview(
                              bills: upcoming,
                              now: now,
                              onTap: () => context.push('/upcoming'),
                            ),
                          ],
                          const SizedBox(height: 24),
                          const SectionHeader(title: 'Quick actions'),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _QuickAction(
                                  icon: AppIcons.expense(
                                    size: 20,
                                    color: scheme.negative,
                                  ),
                                  label: 'Add expense',
                                  background: scheme.negativeSoft,
                                  onTap: () => showAddTransactionSheet(
                                    context,
                                    type: TransactionType.expense,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _QuickAction(
                                  icon: AppIcons.income(
                                    size: 20,
                                    color: scheme.positive,
                                  ),
                                  label: 'Add income',
                                  background: scheme.positiveSoft,
                                  onTap: () => showAddTransactionSheet(
                                    context,
                                    type: TransactionType.income,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _QuickAction(
                                  icon: AppIcons.account(
                                    size: 20,
                                    color: scheme.info,
                                  ),
                                  label: 'Accounts',
                                  background: scheme.infoSoft,
                                  onTap: () => context.push('/accounts'),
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
                              icon: AppIcons.transactions(size: 22),
                              title: 'No transactions yet',
                              message: 'Add your first income or expense to get started.',
                            )
                          else
                            for (var i = 0; i < recent.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: StaggeredEntrance(
                                  index: i,
                                  child: TransactionTile(
                                    transaction: recent[i],
                                    onTap: () => context.push(
                                      '/transactions/${recent[i].id}',
                                    ),
                                  ),
                                ),
                              ),
                          const SizedBox(height: 12),
                        ],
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

  static String _greeting(DateTime now) {
    if (now.hour < 12) return 'Good morning';
    if (now.hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  static List<BillRecord> _upcomingBills(List<BillRecord> bills, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final active = bills.where((bill) => bill.status == 'active').toList()
      ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    return active.where((bill) {
      final diff = bill.nextDueDate.difference(today).inDays;
      return diff <= 30;
    }).toList();
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({
    required this.greeting,
    required this.name,
    required this.initials,
    required this.monthLabel,
    required this.totalBalanceLabel,
    required this.incomeLabel,
    required this.expenseLabel,
    required this.hidden,
    required this.onProfile,
    required this.onSettings,
    required this.onTogglePrivacy,
  });

  final String greeting;
  final String name;
  final String initials;
  final String monthLabel;
  final String totalBalanceLabel;
  final String incomeLabel;
  final String expenseLabel;
  final bool hidden;
  final VoidCallback onProfile;
  final VoidCallback onSettings;
  final VoidCallback onTogglePrivacy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 58),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Material(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: CircleBorder(
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.28),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onProfile,
                    child: SizedBox(
                      width: 44,
                      height: 44,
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
                _HeroIconButton(
                  icon: AppIcons.settings(size: 20, color: Colors.white),
                  tooltip: 'Settings',
                  onTap: onSettings,
                ),
              ],
            ),
            const SizedBox(height: 26),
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
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 11,
                        color: Colors.white70,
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
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: AnimatedSwitcher(
                      duration: AppMotion.of(context, AppMotion.fast),
                      child: Text(
                        totalBalanceLabel,
                        key: ValueKey(totalBalanceLabel),
                        style: theme.textTheme.displaySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: hidden ? 'Show balances' : 'Hide balances',
                  onPressed: onTogglePrivacy,
                  icon: Icon(
                    hidden
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: Colors.white70,
                    size: 21,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _HeroStat(
                    label: 'Income',
                    amount: incomeLabel,
                    icon: Icons.south_west_rounded,
                    iconColor: const Color(0xFF0A7F5B),
                    iconBackground: const Color(0xFFA9F0DA),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _HeroStat(
                    label: 'Expense',
                    amount: expenseLabel,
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
        color: Colors.white.withValues(alpha: 0.12),
        shape: CircleBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.24)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(width: 42, height: 42, child: icon),
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.label,
    required this.amount,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
  });

  final String label;
  final String amount;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconBackground,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 15),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    amount,
                    style: theme.textTheme.labelLarge?.copyWith(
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
    required this.hideBalances,
  });

  final List<Account> accounts;
  final Map<int, double> balances;
  final bool hideBalances;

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
              size: 36,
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
            Icon(Icons.arrow_forward_rounded, color: scheme.primary, size: 20),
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
          height: 106,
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
                width: 156,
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
                          hideBalances
                              ? '••••••'
                              : Formatters.money(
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
    final positive = net >= 0 || !hasActivity;
    final accent = positive ? scheme.accent : scheme.negative;
    final iconSurface = positive ? scheme.accentSoft : scheme.negativeSoft;
    final radius = BorderRadius.circular(24);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.accentWash,
        borderRadius: radius,
        border: Border.all(color: scheme.accentWashBorder),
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
                    color: iconSurface,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(Icons.insights_rounded, color: accent, size: 22),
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
                              color: scheme.surface.withValues(
                                alpha: isDark ? 0.5 : 0.85,
                              ),
                              borderRadius: BorderRadius.circular(999),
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
                Icon(Icons.arrow_forward_rounded, color: accent, size: 19),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UpcomingPreview extends StatelessWidget {
  const _UpcomingPreview({
    required this.bills,
    required this.now,
    required this.onTap,
  });

  final List<BillRecord> bills;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final today = DateTime(now.year, now.month, now.day);
    return AppCard(
      borderRadius: BorderRadius.circular(22),
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        children: [
          for (var i = 0; i < bills.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            Builder(
              builder: (context) {
                final bill = bills[i];
                final days = bill.nextDueDate.difference(today).inDays;
                final overdue = days < 0;
                final dueLabel = overdue
                    ? '${-days}d overdue'
                    : days == 0
                    ? 'Due today'
                    : days == 1
                    ? 'Due tomorrow'
                    : 'Due in $days days';
                final statusColor = overdue ? scheme.negative : scheme.accent;
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.receipt_long_rounded,
                          size: 19,
                          color: statusColor,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              bill.name,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              dueLabel,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: statusColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        Formatters.money(
                          bill.expectedAmount,
                          currency: bill.currencyCode,
                        ),
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.background,
    required this.onTap,
  });

  final Widget icon;
  final String label;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
      shadow: const [],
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
            child: Center(child: icon),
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

class _ReminderBanner extends StatelessWidget {
  const _ReminderBanner({
    required this.reminders,
    required this.hideBalances,
    required this.onTap,
  });

  final List<BillRecord> reminders;
  final bool hideBalances;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final first = reminders.first;
    final dueDate = DateTime(
      first.nextDueDate.year,
      first.nextDueDate.month,
      first.nextDueDate.day,
    );
    final days = dueDate.difference(today).inDays;
    final overdueCount = reminders.where((bill) {
      final due = DateTime(
        bill.nextDueDate.year,
        bill.nextDueDate.month,
        bill.nextDueDate.day,
      );
      return due.isBefore(today);
    }).length;
    final hasOverdue = overdueCount > 0;
    final accent = hasOverdue ? scheme.negative : scheme.warning;
    final background = hasOverdue ? scheme.negativeSoft : scheme.warningSoft;

    final dueLabel = days < 0
        ? (days == -1 ? 'overdue by 1 day' : 'overdue by ${-days} days')
        : days == 0
        ? 'due today'
        : days == 1
        ? 'due tomorrow'
        : 'due in $days days';
    final amount = hideBalances
        ? ''
        : ' · ${Formatters.money(first.expectedAmount, currency: first.currencyCode)}';
    final more = reminders.length > 1
        ? ' and ${reminders.length - 1} more'
        : '';

    return AppCard(
      borderRadius: BorderRadius.circular(22),
      padding: const EdgeInsets.all(14),
      color: background,
      borderSide: BorderSide(color: accent.withValues(alpha: 0.28)),
      shadow: const [],
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Center(child: AppIcons.bell(size: 18, color: accent)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasOverdue
                      ? (overdueCount == 1
                            ? '1 overdue bill'
                            : '$overdueCount overdue bills')
                      : (reminders.length == 1
                            ? '1 bill needs attention'
                            : '${reminders.length} bills need attention'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${first.name} $dueLabel$amount$more',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AppIcons.chevronRight(size: 16, color: accent),
        ],
      ),
    );
  }
}
