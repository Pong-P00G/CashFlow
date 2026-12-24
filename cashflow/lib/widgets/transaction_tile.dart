import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/utils/formatters.dart';
import '../models/enums.dart';
import '../models/transaction.dart';
import '../providers/finance_providers.dart';
import 'amount_text.dart';
import 'app_card.dart';
import 'category_badge.dart';

/// One transaction row used on lists and previews.
class TransactionTile extends ConsumerWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    this.onTap,
    this.showDate = true,
  });

  final TransactionModel transaction;
  final VoidCallback? onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final category = ref.watch(categoriesByIdProvider)[transaction.categoryId];
    final account = ref.watch(accountsByIdProvider)[transaction.accountId];

    final parts = <String>[
      category?.categoryName ?? transaction.type.label,
      if (account != null) account.accountName,
      if (transaction.status != TransactionStatus.posted)
        transaction.status.label,
    ];

    return AppCard(
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      onTap: onTap,
      child: Row(
        children: [
          CategoryBadge(
            icon: category?.icon,
            colorHex: category?.color ?? _typeColor(transaction.type),
            size: 42,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.title,
                  style: theme.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  parts.join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AmountText(
                amount: transaction.amount,
                currency: transaction.currencyCode,
                type: transaction.type,
                style: theme.textTheme.titleSmall,
              ),
              if (showDate) ...[
                const SizedBox(height: 2),
                Text(
                  Formatters.date(transaction.transactionDate),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  static String _typeColor(TransactionType type) {
    switch (type) {
      case TransactionType.income:
        return '#15B77E';
      case TransactionType.expense:
        return '#FF6B4A';
      case TransactionType.transfer:
        return '#6558F5';
    }
  }
}

/// Keeps the semantic type colors available to other widgets that render
/// transaction-like rows.
Color transactionTypeColor(TransactionType type) {
  switch (type) {
    case TransactionType.income:
      return AppColors.emerald;
    case TransactionType.expense:
      return AppColors.coral;
    case TransactionType.transfer:
      return AppColors.iris;
  }
}
