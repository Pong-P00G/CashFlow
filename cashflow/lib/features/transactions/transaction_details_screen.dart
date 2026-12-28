import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/icon_utils.dart';
import '../../models/enums.dart';
import '../../models/transaction.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/confirm_dialog.dart';

/// Displays transaction details in a gradient hero card with Edit/Delete
/// actions and an icon-led information card, then allows editing or deletion.
class TransactionDetailsScreen extends ConsumerWidget {
  const TransactionDetailsScreen({super.key, required this.transaction});

  final TransactionModel transaction;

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
      await ref.read(transactionsControllerProvider.notifier).delete(
        transaction.id,
      );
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

    final rows = <(String, String)>[
      ('Date', Formatters.dateTime(transaction.transactionDate)),
      ('Type', transaction.type.label),
      ('Category', category?.categoryName ?? 'Uncategorized'),
      ('Account', account?.accountName ?? '—'),
      if (transaction.type == TransactionType.transfer)
        ('To account', destination?.accountName ?? '—'),
      ('Merchant', transaction.merchantName ?? '—'),
      ('Description', transaction.description ?? '—'),
      ('Payment method', transaction.paymentMethod.label),
      ('Status', transaction.status.label),
      if (transaction.note != null) ('Note', transaction.note!),
      if (transaction.locationName != null)
        ('Location', transaction.locationName!),
    ];

    final categoryName = category?.categoryName ?? 'Uncategorized';
    final accountName = account?.accountName ?? '—';
    final canDelete = transaction.type != TransactionType.transfer;

    final detailRows = <Widget>[
      _DetailRow(
        icon: IconUtils.category(category?.icon),
        label: 'Category',
        value: categoryName,
        iconColor: category == null
            ? scheme.primary
            : AppColors.fromHex(category.color, fallback: scheme.primary),
      ),
      _DetailRow(
        icon: Icons.event_rounded,
        label: 'Date & time',
        value: Formatters.dateTime(transaction.transactionDate),
      ),
      _DetailRow(
        icon: account?.accountType.icon ?? Icons.account_balance_wallet_rounded,
        label: 'Account',
        value: accountName,
      ),
      if (transaction.type == TransactionType.transfer)
        _DetailRow(
          icon: Icons.swap_horiz_rounded,
          label: 'To account',
          value: destination?.accountName ?? '—',
        ),
      _DetailRow(
        icon: transaction.paymentMethod.icon,
        label: 'Payment method',
        value: transaction.paymentMethod.label,
      ),
      if (_hasText(transaction.merchantName))
        _DetailRow(
          icon: Icons.storefront_rounded,
          label: 'Merchant',
          value: transaction.merchantName!.trim(),
        ),
      if (_hasText(transaction.description))
        _DetailRow(
          icon: Icons.notes_rounded,
          label: 'Description',
          value: transaction.description!.trim(),
        ),
      if (_hasText(transaction.note))
        _DetailRow(
          icon: Icons.sticky_note_2_outlined,
          label: 'Note',
          value: transaction.note!.trim(),
        ),
      if (_hasText(transaction.locationName))
        _DetailRow(
          icon: Icons.location_on_outlined,
          label: 'Location',
          value: transaction.locationName!.trim(),
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction details'),
        actions: [
          IconButton(
            tooltip: 'Edit transaction',
<<<<<<< HEAD
            onPressed: () =>
                context.push('/transactions/${transaction.id}/edit'),
=======
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TransactionFormScreen(
                    transactionId: transaction.id,
                  ),
                ),
              );
            },
>>>>>>> a270cc7d8ae13510fe6c7c0f06aabdc3d110842f
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildRow(
              context,
              'Date',
              Formatters.dateTime(transaction.transactionDate),
            ),
            _buildRow(context, 'Type', transaction.type.label),
            _buildRow(
              context,
              'Category',
              category?.categoryName ?? 'Uncategorized',
            ),
            _buildRow(
              context,
              'Account',
              account?.accountName ?? '—',
            ),
            if (transaction.type == TransactionType.transfer)
              _buildRow(
                context,
                'To account',
                destination?.accountName ?? '—',
              ),
            _buildRow(
              context,
              'Amount',
              Formatters.money(
                transaction.amount,
                currency: transaction.currencyCode,
              ),
            ),
            _buildRow(context, 'Merchant', transaction.merchantName ?? '—'),
            _buildRow(context, 'Description', transaction.description ?? '—'),
            _buildRow(
              context,
              'Payment method',
              transaction.paymentMethod.label,
            ),
            if (transaction.note != null)
              _buildRow(context, 'Note', transaction.note!),
            if (transaction.locationName != null)
              _buildRow(context, 'Location', transaction.locationName!),
            const SizedBox(height: AppSpacing.xl),
            if (transaction.type != TransactionType.transfer)
              _buildDeleteButton(context, ref),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildDeleteButton(BuildContext context, WidgetRef ref) {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton.icon(
        onPressed: () async {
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
        },
        icon: const Icon(Icons.delete_outlined, size: 20),
        label: const Text('Delete'),
      ),
    );
  }
}
