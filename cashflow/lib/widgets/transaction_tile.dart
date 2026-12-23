import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    final category = ref.watch(categoriesByIdProvider)[transaction.categoryId];
    final account = ref.watch(accountsByIdProvider)[transaction.accountId];

    final parts = <String>[
      category?.categoryName ?? transaction.type.label,
      if (account != null) account.accountName,
    ];

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          CategoryBadge(
            icon: category?.icon,
            colorHex: category?.color ?? _typeColor(transaction.type),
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
                  transaction.status == TransactionStatus.posted
                      ? parts.join(' · ')
                      : '${parts.join(' · ')} · ${transaction.status.label}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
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
                    color: theme.colorScheme.onSurfaceVariant,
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
        return '#059669';
      case TransactionType.expense:
        return '#DC2626';
      case TransactionType.transfer:
        return '#6366F1';
    }
  }
}
