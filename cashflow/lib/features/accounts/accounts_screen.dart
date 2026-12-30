import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/account.dart';
import '../../providers/finance_providers.dart';
import '../../providers/settings_providers.dart';
import '../../widgets/amount_text.dart';
import '../../widgets/app_bar_action.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../core/icons/app_icons.dart';
import 'account_dialogs.dart';

/// Lists accounts and their current balances.
class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    await showAccountFormDialog(
      context,
      currencyCode: ref.read(settingsControllerProvider).currencyCode,
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Account account,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete account?',
      message:
          'Delete "${account.accountName}". Transactions that use this '
          'account must be deleted first.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref
          .read(accountsControllerProvider.notifier)
          .delete(account.accountId);
      if (!context.mounted) return;
      showAppSnackBar(context, 'Account deleted');
    } on ApiException catch (error) {
      if (!context.mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accountsState = ref.watch(accountsControllerProvider);
    final balances = ref.watch(accountBalancesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Accounts'),
        actions: [
          AppBarAction(
            icon: Icons.add_rounded,
            tooltip: 'Add account',
            onPressed: () => _add(context, ref),
          ),
        ],
      ),
      body: AsyncValueView<List<Account>>(
        value: accountsState,
        onRetry: () => ref.read(accountsControllerProvider.notifier).refresh(),
        builder: (accounts) {
          if (accounts.isEmpty) {
            return EmptyState(
              icon: AppIcons.wallet(
                size: 34,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: 'No accounts yet',
              message:
                  'Add a wallet, bank account or card to record transactions.',
              actionLabel: 'Add account',
              onAction: () => _add(context, ref),
            );
          }
          return ListView.separated(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              28 + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: accounts.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final account = accounts[index];
              final balance =
                  balances[account.accountId] ?? account.openingBalance;
              return AppCard(
                padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                onTap: () => context.push('/accounts/${account.accountId}'),
                child: Row(
                  children: [
                    CategoryBadge(
                      iconData: account.accountType.icon,
                      colorHex: account.color,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            account.accountName,
                            style: theme.textTheme.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${account.accountType.label} · ${account.currencyCode}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 132),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: AmountText(
                              amount: balance,
                              currency: account.currencyCode,
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete account',
                            iconSize: 20,
                            color: scheme.onSurfaceVariant,
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () => _delete(context, ref, account),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
