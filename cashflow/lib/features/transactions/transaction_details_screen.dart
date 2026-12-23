import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../models/enums.dart';
import '../../models/transaction.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/confirm_dialog.dart';
import 'transaction_form_screen.dart';

/// Displays transaction details and allows editing or deletion.
class TransactionDetailsScreen extends ConsumerWidget {
  const TransactionDetailsScreen({
    super.key,
    required this.transaction,
  });

  final TransactionModel transaction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesByIdProvider);
    final accounts = ref.watch(accountsByIdProvider);
    final category = categories[transaction.categoryId];
    final account = accounts[transaction.accountId];
    final destination = transaction.destinationAccountId == null
        ? null
        : accounts[transaction.destinationAccountId];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction details'),
        actions: [
          IconButton(
            tooltip: 'Edit transaction',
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
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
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
