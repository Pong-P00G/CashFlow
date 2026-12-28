import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
import '../../widgets/brand_backdrop.dart';
import '../../widgets/confirm_dialog.dart';

/// Displays transaction details in a gradient hero card with Edit/Delete
/// actions and an icon-led information card, then allows editing or deletion.
class TransactionDetailsScreen extends ConsumerWidget {
  const TransactionDetailsScreen({
    super.key,
    required this.transaction,
  });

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
      appBar: AppBar(title: const Text('Details')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HeroCard(
              transaction: transaction,
              categoryName: categoryName,
              categoryIcon: IconUtils.category(category?.icon),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _edit(context),
                    icon: const Icon(Icons.edit_rounded, size: 19),
                    label: const Text('Edit'),
                  ),
                ),
                if (canDelete) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _delete(context, ref),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: scheme.error,
                        side: BorderSide(
                          color: scheme.error.withValues(alpha: 0.28),
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      label: const Text('Delete'),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 26),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 10),
              child: Text(
                'Transaction details',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.15,
                ),
              ),
            ),
            AppCard(
              borderRadius: BorderRadius.circular(24),
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (var i = 0; i < detailRows.length; i++) ...[
                    detailRows[i],
                    if (i != detailRows.length - 1)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        child: Divider(
                          height: 1,
                          color: scheme.outlineVariant.withValues(alpha: 0.7),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static bool _hasText(String? value) =>
      value != null && value.trim().isNotEmpty;
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.transaction,
    required this.categoryName,
    required this.categoryIcon,
  });

  final TransactionModel transaction;
  final String categoryName;
  final IconData categoryIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final prefix = switch (transaction.type) {
      TransactionType.income => '+',
      TransactionType.expense => '-',
      TransactionType.transfer => '',
    };
    final amountText =
        '$prefix${Formatters.money(transaction.amount, currency: transaction.currencyCode)}';
    final subtitle = categoryName == transaction.type.label
        ? categoryName
        : '$categoryName · ${transaction.type.label}';
    final statusColor = switch (transaction.status) {
      TransactionStatus.posted => const Color(0xFF5EE6B0),
      TransactionStatus.pending => const Color(0xFFFFD66B),
      TransactionStatus.failed => const Color(0xFFFF8E7A),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.royal.withValues(alpha: 0.24),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: HeroBackdrop(
        gradient: AppColors.transactionGradient,
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
          child: Column(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.30),
                    width: 1.2,
                  ),
                ),
                child: Icon(
                  categoryIcon,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                transaction.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  amountText,
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: Colors.white,
                    fontSize: 38,
                    fontWeight: FontWeight.w700,
                    height: 1.05,
                    letterSpacing: -1.1,
                    fontFeatures: AppTypography.tabularFigures,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  _GlassChip(
                    leading: Icon(
                      Icons.calendar_today_rounded,
                      size: 12,
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                    label: Formatters.dateTime(transaction.transactionDate),
                  ),
                  _GlassChip(
                    leading: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    label: transaction.status.label,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassChip extends StatelessWidget {
  const _GlassChip({required this.leading, required this.label});

  final Widget leading;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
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
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = iconColor ?? scheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 19, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.3,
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
