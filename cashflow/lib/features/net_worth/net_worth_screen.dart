import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/icons/app_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../models/account.dart';
import '../../providers/finance_providers.dart';
import '../../providers/net_worth_providers.dart';
import '../../providers/settings_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/brand_backdrop.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_header.dart';
import '../../widgets/staggered_entrance.dart';

/// Net worth screen: total assets minus liabilities from the user's accounts,
/// with a list of asset and liability accounts.
class NetWorthScreen extends ConsumerStatefulWidget {
  const NetWorthScreen({super.key});

  @override
  ConsumerState<NetWorthScreen> createState() => _NetWorthScreenState();
}

class _NetWorthScreenState extends ConsumerState<NetWorthScreen> {
  Future<void> _refresh() async {
    await Future.wait([
      ref.read(accountsControllerProvider.notifier).refresh(),
      ref.read(transactionsControllerProvider.notifier).refresh(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accountsState = ref.watch(accountsControllerProvider);
    final summary = ref.watch(netWorthSummaryProvider);
    final currency = ref.watch(settingsControllerProvider).currencyCode;

    return Scaffold(
      appBar: AppBar(title: const Text('Net worth')),
      body: AsyncValueView<List<Account>>(
        value: accountsState,
        onRetry: () => ref.read(accountsControllerProvider.notifier).refresh(),
        builder: (accounts) {
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                28 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                _NetWorthHero(summary: summary, currency: currency),
                const SizedBox(height: 24),
                if (accounts.isEmpty)
                  EmptyState(
                    icon: AppIcons.netWorth(size: 22, color: scheme.accent),
                    title: 'No accounts yet',
                    message:
                        'Add a bank account, wallet or card to see your assets and liabilities here.',
                    actionLabel: 'Add an account',
                    onAction: () => context.push('/accounts'),
                  )
                else ...[
                  const SectionHeader(title: 'Assets'),
                  const SizedBox(height: 10),
                  if (summary.assetAccounts.isEmpty)
                    const _EmptySectionCard(
                      text:
                          'No assets yet. Accounts with a positive balance will show here.',
                    )
                  else
                    for (var i = 0; i < summary.assetAccounts.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: StaggeredEntrance(
                          index: i,
                          child: _AccountWorthRow(
                            account: summary.assetAccounts[i],
                            balance:
                                summary.balances[summary
                                    .assetAccounts[i]
                                    .accountId] ??
                                0,
                            share: summary.assets > 0
                                ? (summary.balances[summary
                                              .assetAccounts[i]
                                              .accountId] ??
                                          0) /
                                      summary.assets
                                : 0,
                            positive: true,
                            onTap: () => context.push(
                              '/accounts/${summary.assetAccounts[i].accountId}',
                            ),
                          ),
                        ),
                      ),
                  const SizedBox(height: 12),
                  const SectionHeader(title: 'Liabilities'),
                  const SizedBox(height: 10),
                  if (summary.liabilityAccounts.isEmpty)
                    const _EmptySectionCard(
                      text:
                          'No liabilities. Accounts with a negative balance will show here.',
                    )
                  else
                    for (var i = 0; i < summary.liabilityAccounts.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: StaggeredEntrance(
                          index: i,
                          child: _AccountWorthRow(
                            account: summary.liabilityAccounts[i],
                            balance:
                                summary.balances[summary
                                    .liabilityAccounts[i]
                                    .accountId] ??
                                0,
                            share: summary.liabilities > 0
                                ? -(summary.balances[summary
                                              .liabilityAccounts[i]
                                              .accountId] ??
                                          0) /
                                      summary.liabilities
                                : 0,
                            positive: false,
                            onTap: () => context.push(
                              '/accounts/${summary.liabilityAccounts[i].accountId}',
                            ),
                          ),
                        ),
                      ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NetWorthHero extends StatelessWidget {
  const _NetWorthHero({required this.summary, required this.currency});

  final NetWorthSummary summary;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPositive = summary.netWorth >= 0;

    return HeroBackdrop(
      gradient: AppColors.heroGradient,
      borderRadius: BorderRadius.circular(28),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Text(
                    'NET WORTH',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: AppIcons.netWorth(size: 16, color: Colors.white70),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                Formatters.money(summary.netWorth, currency: currency),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              summary.accountCount == 0
                  ? 'Start tracking your net worth'
                  : '${summary.accountCount} ${summary.accountCount == 1 ? 'account' : 'accounts'} · tracked in $currency',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.78),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _HeroStat(
                      label: 'Assets',
                      amount: summary.assets,
                      currency: currency,
                      color: isPositive
                          ? AppColors.emeraldBright
                          : Colors.white,
                      icon: AppIcons.trendUp(
                        size: 14,
                        color: AppColors.emeraldBright,
                      ),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 34,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _HeroStat(
                      label: 'Liabilities',
                      amount: summary.liabilities,
                      currency: currency,
                      color: AppColors.coralBright,
                      icon: AppIcons.trendDown(
                        size: 14,
                        color: AppColors.coralBright,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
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
    required this.color,
    required this.icon,
  });

  final String label;
  final double amount;
  final String currency;
  final Color color;
  final Widget icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            icon,
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            Formatters.money(amount, currency: currency),
            style: theme.textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              fontFeatures: AppTypography.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

class _AccountWorthRow extends StatelessWidget {
  const _AccountWorthRow({
    required this.account,
    required this.balance,
    required this.share,
    required this.positive,
    required this.onTap,
  });

  final Account account;
  final double balance;
  final double share;
  final bool positive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final shownBalance = positive ? balance : -balance;
    final color = positive ? scheme.positive : scheme.negative;

    return AppCard(
      borderRadius: BorderRadius.circular(22),
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        children: [
          Row(
            children: [
              CategoryBadge(
                iconData: account.accountType.icon,
                colorHex: account.color,
                size: 36,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.accountName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${account.accountType.label} · ${account.currencyCode}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    Formatters.money(
                      shownBalance,
                      currency: account.currencyCode,
                    ),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AppProgressBar(value: share, color: color, height: 6),
        ],
      ),
    );
  }
}

class _EmptySectionCard extends StatelessWidget {
  const _EmptySectionCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      borderRadius: BorderRadius.circular(22),
      padding: const EdgeInsets.all(15),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          height: 1.4,
        ),
      ),
    );
  }
}
