import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/enums.dart';
import '../../models/transaction.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/amount_text.dart';
import '../../widgets/app_bar_action.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/confirm_dialog.dart';
import 'transaction_form_screen.dart';

/// Displays transaction details and allows editing or deletion.
class TransactionDetailsScreen extends ConsumerWidget {
  const TransactionDetailsScreen({super.key, required this.transaction});

  final TransactionModel transaction;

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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction details'),
        actions: [
          AppBarAction(
            icon: Icons.edit_outlined,
            tooltip: 'Edit transaction',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      TransactionFormScreen(transactionId: transaction.id),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
              borderRadius: BorderRadius.circular(28),
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(scheme.surface, typeColor, 0.10)!,
                  scheme.surface,
                ],
              ),
              shadow: [
                BoxShadow(
                  color: scheme.softShadow,
                  blurRadius: 26,
                  offset: const Offset(0, 12),
                  spreadRadius: -14,
                ),
              ],
              child: Column(
                children: [
                  CategoryBadge(
                    icon: category?.icon,
                    colorHex: category?.color,
                    size: 58,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    transaction.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AmountText(
                      amount: transaction.amount,
                      currency: transaction.currencyCode,
                      type: transaction.type,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: typeColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          switch (transaction.type) {
                            TransactionType.income => Icons.south_west_rounded,
                            TransactionType.expense => Icons.north_east_rounded,
                            TransactionType.transfer =>
                              Icons.swap_horiz_rounded,
                          },
                          size: 15,
                          color: typeColor,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${transaction.type.label} · '
                          '${transaction.paymentMethod.label}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: typeColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              borderRadius: BorderRadius.circular(26),
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < rows.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color: scheme.outlineVariant.withValues(alpha: 0.7),
                      ),
                    _DetailRow(label: rows[i].$1, value: rows[i].$2),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (transaction.type != TransactionType.transfer)
              _buildDeleteButton(context, ref),
          ],
        ),
      ),
    );
  }

  Widget _buildDeleteButton(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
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
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.negative,
        backgroundColor: scheme.negative.withValues(alpha: 0.06),
        minimumSize: const Size.fromHeight(50),
        side: BorderSide(color: scheme.negative.withValues(alpha: 0.32)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: Theme.of(context).textTheme.labelLarge
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      icon: const Icon(Icons.delete_outlined, size: 20),
      label: const Text('Delete transaction'),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
