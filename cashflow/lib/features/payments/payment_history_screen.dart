import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/icons/app_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../models/workspace.dart';
import '../../providers/settings_providers.dart';
import '../../providers/upcoming_providers.dart';
import '../../providers/workspace_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/brand_backdrop.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/staggered_entrance.dart';

enum _PaymentFilter { all, paid, pending, failed }

enum _PaymentStatus { paid, pending, failed }

_PaymentStatus _paymentStatus(BillPaymentRecord payment) {
  final status = payment.status.toLowerCase();
  if (status == 'success' || status == 'paid' || status == 'completed') {
    return _PaymentStatus.paid;
  }
  if (status == 'failed' || status == 'error') return _PaymentStatus.failed;
  return _PaymentStatus.pending;
}

String _filterLabel(_PaymentFilter filter) {
  switch (filter) {
    case _PaymentFilter.all:
      return 'All';
    case _PaymentFilter.paid:
      return 'Paid';
    case _PaymentFilter.pending:
      return 'Pending';
    case _PaymentFilter.failed:
      return 'Failed';
  }
}

/// Payment history screen: every bill payment with status, amount and a link
/// to the transaction that was created when the bill was marked paid.
class PaymentHistoryScreen extends ConsumerStatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  ConsumerState<PaymentHistoryScreen> createState() =>
      _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends ConsumerState<PaymentHistoryScreen> {
  _PaymentFilter _filter = _PaymentFilter.all;

  Future<void> _refresh() {
    return ref.read(billPaymentsControllerProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final paymentsState = ref.watch(billPaymentsControllerProvider);
    final controllerBills =
        ref.watch(billsControllerProvider).value ?? const <BillRecord>[];
    final workspaceBills = ref.watch(billsProvider);
    final billNames = <int, String>{
      for (final bill in workspaceBills) bill.billId: bill.name,
      for (final bill in controllerBills) bill.billId: bill.name,
    };
    final currency = ref.watch(settingsControllerProvider).currencyCode;

    return Scaffold(
      appBar: AppBar(title: const Text('Payment history')),
      body: AsyncValueView<List<BillPaymentRecord>>(
        value: paymentsState,
        onRetry: _refresh,
        builder: (payments) {
          final sorted = [...payments]
            ..sort((a, b) {
              final aDate = a.paidAt ?? a.dueDate;
              final bDate = b.paidAt ?? b.dueDate;
              return bDate.compareTo(aDate);
            });
          final filtered = sorted.where((payment) {
            if (_filter == _PaymentFilter.all) return true;
            final status = _paymentStatus(payment);
            return switch (_filter) {
              _PaymentFilter.paid => status == _PaymentStatus.paid,
              _PaymentFilter.pending => status == _PaymentStatus.pending,
              _PaymentFilter.failed => status == _PaymentStatus.failed,
              _PaymentFilter.all => true,
            };
          }).toList();

          final now = DateTime.now();
          var paidThisMonth = 0.0;
          var paidCount = 0;
          var pendingCount = 0;
          var failedCount = 0;
          for (final payment in payments) {
            switch (_paymentStatus(payment)) {
              case _PaymentStatus.paid:
                paidCount++;
                final when = payment.paidAt ?? payment.dueDate;
                if (when.year == now.year && when.month == now.month) {
                  paidThisMonth += payment.amount;
                }
              case _PaymentStatus.pending:
                pendingCount++;
              case _PaymentStatus.failed:
                failedCount++;
            }
          }

          final grouped = <Widget>[];
          DateTime? currentDay;
          var itemIndex = 0;
          for (final payment in filtered) {
            final when = payment.paidAt ?? payment.dueDate;
            final day = DateTime(when.year, when.month, when.day);
            if (currentDay == null || day != currentDay) {
              currentDay = day;
              grouped.add(
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 8),
                  child: Text(
                    Formatters.dayLabel(when).toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
              );
            }
            grouped.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: StaggeredEntrance(
                  index: itemIndex++,
                  child: _PaymentCard(
                    payment: payment,
                    billName: billNames[payment.billId] ?? 'Bill #${payment.billId}',
                    status: _paymentStatus(payment),
                    onTap: payment.transactionId == null
                        ? null
                        : () => context.push(
                            '/transactions/${payment.transactionId}',
                          ),
                  ),
                ),
              ),
            );
          }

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
                _PaymentsHero(
                  paidThisMonth: paidThisMonth,
                  paidCount: paidCount,
                  pendingCount: pendingCount,
                  failedCount: failedCount,
                  currency: currency,
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final filter in _PaymentFilter.values) ...[
                        _FilterPill(
                          label: _filterLabel(filter),
                          selected: _filter == filter,
                          onTap: () => setState(() => _filter = filter),
                        ),
                        if (filter != _PaymentFilter.values.last)
                          const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (filtered.isEmpty)
                  EmptyState(
                    icon: AppIcons.receipt(size: 22, color: scheme.accent),
                    title: payments.isEmpty
                        ? 'No payments yet'
                        : 'No ${_filterLabel(_filter).toLowerCase()} payments',
                    message: payments.isEmpty
                        ? 'Payments appear here when you mark a bill as paid.'
                        : 'Try a different filter to see more payments.',
                    actionLabel: payments.isEmpty ? 'View bills' : null,
                    onAction: payments.isEmpty
                        ? () => context.push('/upcoming')
                        : null,
                  )
                else
                  ...grouped,
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PaymentsHero extends StatelessWidget {
  const _PaymentsHero({
    required this.paidThisMonth,
    required this.paidCount,
    required this.pendingCount,
    required this.failedCount,
    required this.currency,
  });

  final double paidThisMonth;
  final int paidCount;
  final int pendingCount;
  final int failedCount;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                    'PAID THIS MONTH',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const Spacer(),
                AppIcons.receipt(size: 18, color: Colors.white70),
              ],
            ),
            const SizedBox(height: 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                Formatters.money(paidThisMonth, currency: currency),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              paidCount == 0 && pendingCount == 0
                  ? 'No bill payments recorded yet'
                  : '$paidCount paid · $pendingCount pending',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.78),
              ),
            ),
            if (failedCount > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.coral.withValues(alpha: 0.26),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.coralBright.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcons.warning(size: 15, color: Colors.white),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '$failedCount failed ${failedCount == 1 ? 'payment' : 'payments'}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: selected ? scheme.primary : scheme.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        hoverColor: selected
            ? scheme.onPrimary.withValues(alpha: 0.16)
            : scheme.accent.withValues(alpha: 0.10),
        highlightColor: selected
            ? scheme.onPrimary.withValues(alpha: 0.22)
            : scheme.accent.withValues(alpha: 0.16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({
    required this.payment,
    required this.billName,
    required this.status,
    this.onTap,
  });

  final BillPaymentRecord payment;
  final String billName;
  final _PaymentStatus status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (statusLabel, statusColor, statusBg) = switch (status) {
      _PaymentStatus.paid => ('Paid', scheme.positive, scheme.positiveSoft),
      _PaymentStatus.pending => ('Pending', scheme.warning, scheme.warningSoft),
      _PaymentStatus.failed => ('Failed', scheme.negative, scheme.negativeSoft),
    };
    final notes = (payment.notes ?? '').trim();
    final reference = (payment.confirmationCode ?? '').trim();

    return AppCard(
      borderRadius: BorderRadius.circular(22),
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CategoryBadge(
                iconData: Icons.receipt_long_rounded,
                size: 36,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      billName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      payment.paidAt == null
                          ? 'Due ${Formatters.date(payment.dueDate)}'
                          : 'Due ${Formatters.date(payment.dueDate)} · Paid ${Formatters.date(payment.paidAt!)}',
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Formatters.money(
                      payment.amount,
                      currency: payment.currencyCode,
                    ),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                ),
              ),
              if (reference.isNotEmpty) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Ref $reference',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              notes,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (onTap != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.receipt_long_rounded, size: 14, color: scheme.accent),
                const SizedBox(width: 5),
                Text(
                  'View transaction',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
