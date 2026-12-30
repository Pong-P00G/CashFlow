import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../models/account.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_bar_action.dart';
import '../../widgets/amount_text.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_header.dart';
import '../../widgets/transaction_tile.dart';
import '../transactions/add_transaction_sheet.dart';

/// Details for a single account: current balance and its transaction history.
class AccountDetailsScreen extends ConsumerWidget {
  const AccountDetailsScreen({super.key, required this.account});

  final Account account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final balance =
        ref.watch(accountBalancesProvider)[account.accountId] ??
        account.openingBalance;
    final allTransactions = ref.watch(sortedTransactionsProvider);
    final accountTransactions = allTransactions
        .where((t) => t.accountId == account.accountId)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(account.accountName),
        actions: [
          AppBarAction(
            icon: Icons.add_rounded,
            tooltip: 'Add transaction',
            onPressed: () =>
                showAddTransactionSheet(context, accountId: account.accountId),
          ),
          AppBarAction(
            icon: Icons.edit_rounded,
            tooltip: 'Edit account',
            onPressed: () {},
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref
            .read(accountsControllerProvider.notifier)
            .refresh()
            .then(
              (_) =>
                  ref.read(transactionsControllerProvider.notifier).refresh(),
            ),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            28 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CategoryBadge(
                          iconData: account.accountType.icon,
                          colorHex: account.color,
                          size: 44,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                account.accountName,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${account.accountType.label} · ${account.currencyCode}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AmountText(
                          amount: balance,
                          currency: account.currencyCode,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: _InfoChip(
                            label: 'Opening balance',
                            value: Formatters.money(
                              account.openingBalance,
                              currency: account.currencyCode,
                            ),
                          ),
                        ),
                        Expanded(
                          child: _InfoChip(
                            label: 'Account type',
                            value: account.accountType.label,
                          ),
                        ),
                        Expanded(
                          child: _InfoChip(
                            label: 'Currency',
                            value: account.currencyCode,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SectionHeader(
                title: 'Transaction history',
                actionLabel: 'All transactions',
                onAction: () => context.go('/transactions'),
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              ),
              if (accountTransactions.isEmpty)
                EmptyState(
                  icon: CategoryBadge(
                    iconData: account.accountType.icon,
                    colorHex: account.color,
                    size: 28,
                  ),
                  title: 'No transactions yet',
                  message: 'Add an income or expense to see activity on this account.',
                  actionLabel: 'Add transaction',
                  onAction: () => showAddTransactionSheet(
                    context,
                    accountId: account.accountId,
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: accountTransactions.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final transaction = accountTransactions[index];
                    return AppCard(
                      padding: EdgeInsets.zero,
                      color: Colors.transparent,
                      borderSide: BorderSide.none,
                      shadow: const <BoxShadow>[],
                      child: TransactionTile(
                        transaction: transaction,
                        onTap: () =>
                            context.push('/transactions/${transaction.id}'),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small two-line stat chip used inside the account header card.
class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
