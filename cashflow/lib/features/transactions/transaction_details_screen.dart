import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/icon_utils.dart';
import '../../models/enums.dart';
import '../../models/transaction.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/confirm_dialog.dart';

/// Shows one transaction with its amount, metadata and edit/delete actions.
class TransactionDetailsScreen extends ConsumerWidget {
  const TransactionDetailsScreen({super.key, required this.transaction});

  final TransactionModel transaction;

  bool _hasText(String? value) => value != null && value.trim().isNotEmpty;

  void _edit(BuildContext context) {
    context.push('/transactions/${transaction.id}/edit');
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete transaction?',
      message:
          'Delete this ${transaction.type.label.toLowerCase()} transaction?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref
          .read(transactionsControllerProvider.notifier)
          .delete(transaction.id);
      if (!context.mounted) return;
      showAppSnackBar(context, 'Transaction deleted');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/transactions');
      }
    } on ApiException catch (error) {
      if (!context.mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final categories = ref.watch(categoriesByIdProvider);
    final accounts = ref.watch(accountsByIdProvider);
    final category = categories[transaction.categoryId];
    final account = accounts[transaction.accountId];
    final destination = transaction.destinationAccountId == null
        ? null
        : accounts[transaction.destinationAccountId];
    final typeColor = switch (transaction.type) {
      TransactionType.income => scheme.positive,
      TransactionType.expense => scheme.negative,
      TransactionType.transfer => scheme.accent,
    };
    final signedPrefix = switch (transaction.type) {
      TransactionType.income => '+',
      TransactionType.expense => '-',
      TransactionType.transfer => '',
    };
    final rawCategoryColor = category == null
        ? scheme.primary
        : AppColors.fromHex(category.color, fallback: scheme.primary);
    final categoryColor = scheme.brightness == Brightness.dark
        ? AppColors.forDarkSurface(rawCategoryColor)
        : rawCategoryColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction details'),
        actions: [
          IconButton(
            tooltip: 'Edit transaction',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _edit(context),
          ),
          IconButton(
            tooltip: 'Delete transaction',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _delete(context, ref),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          AppCard(
            borderRadius: BorderRadius.circular(26),
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
            child: Column(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(19),
                  ),
                  child: Icon(
                    IconUtils.category(category?.icon),
                    color: categoryColor,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  category?.categoryName ?? 'Uncategorized',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$signedPrefix${Formatters.money(transaction.amount, currency: transaction.currencyCode)}',
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: typeColor,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  transaction.title,
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  Formatters.dateTime(transaction.transactionDate),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            borderRadius: BorderRadius.circular(24),
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _DetailRow(
                  icon: Icons.swap_vert_rounded,
                  label: 'Type',
                  value: transaction.type.label,
                ),
                const Divider(height: 1),
                _DetailRow(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Account',
                  value: account?.accountName ?? '—',
                ),
                if (transaction.type == TransactionType.transfer) ...[
                  const Divider(height: 1),
                  _DetailRow(
                    icon: Icons.swap_horiz_rounded,
                    label: 'To account',
                    value: destination?.accountName ?? '—',
                  ),
                ],
                const Divider(height: 1),
                _DetailRow(
                  icon: Icons.payments_outlined,
                  label: 'Payment method',
                  value: transaction.paymentMethod.label,
                ),
                const Divider(height: 1),
                _DetailRow(
                  icon: Icons.flag_outlined,
                  label: 'Status',
                  value: transaction.status.label,
                ),
                if (_hasText(transaction.merchantName)) ...[
                  const Divider(height: 1),
                  _DetailRow(
                    icon: Icons.storefront_outlined,
                    label: 'Merchant',
                    value: transaction.merchantName!.trim(),
                  ),
                ],
                if (_hasText(transaction.description)) ...[
                  const Divider(height: 1),
                  _DetailRow(
                    icon: Icons.notes_rounded,
                    label: 'Description',
                    value: transaction.description!.trim(),
                  ),
                ],
                if (_hasText(transaction.note)) ...[
                  const Divider(height: 1),
                  _DetailRow(
                    icon: Icons.sticky_note_2_outlined,
                    label: 'Note',
                    value: transaction.note!.trim(),
                  ),
                ],
                if (_hasText(transaction.locationName)) ...[
                  const Divider(height: 1),
                  _DetailRow(
                    icon: Icons.location_on_outlined,
                    label: 'Location',
                    value: transaction.locationName!.trim(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => _delete(context, ref),
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
            label: const Text('Delete transaction'),
            style: OutlinedButton.styleFrom(
              foregroundColor: scheme.negative,
              side: BorderSide(color: scheme.negative.withValues(alpha: 0.4)),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: scheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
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
