import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/icons/app_icons.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../models/account.dart';
import '../../models/category.dart';
import '../../models/enums.dart';
import '../../models/upcoming.dart';
import '../../models/workspace.dart';
import '../../providers/finance_providers.dart';
import '../../providers/settings_providers.dart';
import '../../providers/upcoming_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/brand_backdrop.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/section_header.dart';
import '../../widgets/staggered_entrance.dart';
import 'upcoming_forms.dart';

enum _UpcomingTab { all, bills, recurring }

/// Flagship Upcoming & Recurring screen: scheduled bills with pay/skip flows
/// and recurring income/expense rules.
class UpcomingScreen extends ConsumerStatefulWidget {
  const UpcomingScreen({super.key});

  @override
  ConsumerState<UpcomingScreen> createState() => _UpcomingScreenState();
}

class _UpcomingScreenState extends ConsumerState<UpcomingScreen> {
  _UpcomingTab _tab = _UpcomingTab.all;
  final Set<int> _busyBills = <int>{};
  final Set<int> _busyRecurring = <int>{};

  Future<void> _refresh() async {
    await Future.wait([
      ref.read(billsControllerProvider.notifier).refresh(),
      ref.read(recurringControllerProvider.notifier).refresh(),
    ]);
  }

  Future<void> _addBill() async {
    final created = await showBillFormSheet(context);
    if (created == true && mounted) {
      showAppSnackBar(context, 'Bill added');
    }
  }

  Future<void> _addRecurring() async {
    final created = await showRecurringFormSheet(context);
    if (created == true && mounted) {
      showAppSnackBar(context, 'Recurring transaction added');
    }
  }

  Future<void> _editBill(BillRecord bill) async {
    final updated = await showBillFormSheet(context, bill: bill);
    if (updated == true && mounted) {
      showAppSnackBar(context, 'Bill updated');
    }
  }

  Future<void> _markPaid(BillRecord bill, Account? account) async {
    final l10nAccount = account?.accountName ?? 'linked account';
    final confirmed = await showConfirmDialog(
      context,
      title: 'Mark bill paid?',
      message:
          'Record ${Formatters.money(bill.expectedAmount, currency: bill.currencyCode)} '
          'for "${bill.name}" as an expense from $l10nAccount and advance to '
          'the next cycle.',
      confirmLabel: 'Mark paid',
    );
    if (!confirmed || !mounted) return;
    HapticFeedback.selectionClick();
    setState(() => _busyBills.add(bill.billId));
    try {
      await ref.read(billsControllerProvider.notifier).markPaid(bill);
      if (!mounted) return;
      showAppSnackBar(context, '${bill.name} marked as paid');
    } on ApiException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not record this payment. Try again.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busyBills.remove(bill.billId));
    }
  }

  Future<void> _skipBill(BillRecord bill) async {
    final due = DateTime(
      bill.nextDueDate.year,
      bill.nextDueDate.month,
      bill.nextDueDate.day,
    );
    final next = BillFrequency.fromValue(bill.frequency).advance(due);
    final confirmed = await showConfirmDialog(
      context,
      title: 'Skip this cycle?',
      message: bill.frequency == 'once'
          ? 'This one-time bill will be marked completed without creating a transaction.'
          : 'No transaction will be created. The next due date moves to ${Formatters.date(next)}.',
      confirmLabel: 'Skip',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busyBills.add(bill.billId));
    try {
      await ref.read(billsControllerProvider.notifier).skip(bill);
      if (!mounted) return;
      showAppSnackBar(context, 'Skipped ${bill.name}');
    } on ApiException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Could not skip this bill.', isError: true);
    } finally {
      if (mounted) setState(() => _busyBills.remove(bill.billId));
    }
  }

  Future<void> _deleteBill(BillRecord bill) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete bill?',
      message: 'Delete "${bill.name}"? Past payment records stay in your history.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(billsControllerProvider.notifier).delete(bill);
      if (!mounted) return;
      showAppSnackBar(context, 'Bill deleted');
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Could not delete this bill.', isError: true);
    }
  }

  Future<void> _togglePaused(BillRecord bill) async {
    final nextStatus = bill.status == 'paused' ? 'active' : 'paused';
    try {
      await ref
          .read(billsControllerProvider.notifier)
          .setStatus(bill, nextStatus);
      if (!mounted) return;
      showAppSnackBar(
        context,
        nextStatus == 'paused'
            ? '${bill.name} paused'
            : '${bill.name} resumed',
      );
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Could not update this bill.', isError: true);
    }
  }

  Future<void> _postRecurring(RecurringTransactionRecord rule) async {
    final type = TransactionType.fromValue(rule.transactionType);
    final isIncome = type == TransactionType.income;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Post this occurrence?',
      message:
          'Record ${Formatters.money(rule.amount, currency: rule.currencyCode)} '
          'as ${isIncome ? 'income' : 'an expense'} now and advance the next '
          'run date.',
      confirmLabel: 'Post now',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busyRecurring.add(rule.recurringTransactionId));
    try {
      await ref.read(recurringControllerProvider.notifier).recordNow(rule);
      if (!mounted) return;
      showAppSnackBar(context, 'Posted recurring transaction');
    } on ApiException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not post this transaction.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _busyRecurring.remove(rule.recurringTransactionId));
      }
    }
  }

  Future<void> _skipRecurring(RecurringTransactionRecord rule) async {
    final next = RecurringFrequency.fromValue(
      rule.frequency,
    ).advance(rule.nextRunDate, interval: rule.intervalCount);
    final confirmed = await showConfirmDialog(
      context,
      title: 'Skip next occurrence?',
      message:
          'No transaction will be posted. The next run moves to ${Formatters.date(next)}.',
      confirmLabel: 'Skip',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busyRecurring.add(rule.recurringTransactionId));
    try {
      await ref.read(recurringControllerProvider.notifier).skip(rule);
      if (!mounted) return;
      showAppSnackBar(context, 'Skipped next occurrence');
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Could not skip this occurrence.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _busyRecurring.remove(rule.recurringTransactionId));
      }
    }
  }

  Future<void> _deleteRecurring(RecurringTransactionRecord rule) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete recurring rule?',
      message:
          'Stop this recurring rule? Transactions already posted stay in your history.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(recurringControllerProvider.notifier).delete(rule);
      if (!mounted) return;
      showAppSnackBar(context, 'Recurring rule deleted');
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Could not delete this rule.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final billsState = ref.watch(billsControllerProvider);
    final recurringState = ref.watch(recurringControllerProvider);
    final accounts =
        ref.watch(accountsControllerProvider).value ?? const <Account>[];
    final accountById = {for (final item in accounts) item.accountId: item};
    final categoriesById = ref.watch(categoriesByIdProvider);
    final currency = ref.watch(settingsControllerProvider).currencyCode;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Upcoming & Recurring'),
        actions: [
          IconButton(
            tooltip: 'Payment history',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => context.push('/payments'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Sync'),
            ),
          ),
        ],
      ),
      body: AsyncValueView<List<BillRecord>>(
        value: billsState,
        onRetry: () => ref.read(billsControllerProvider.notifier).refresh(),
        builder: (bills) => AsyncValueView<List<RecurringTransactionRecord>>(
          value: recurringState,
          onRetry: () =>
              ref.read(recurringControllerProvider.notifier).refresh(),
          builder: (recurring) {
            final activeBills = bills.where((b) => b.status == 'active').toList()
              ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
            final otherBills = bills.where((b) => b.status != 'active').toList()
              ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
            final sortedRecurring = [...recurring]
              ..sort((a, b) => a.nextRunDate.compareTo(b.nextRunDate));
            final showBills =
                _tab == _UpcomingTab.all || _tab == _UpcomingTab.bills;
            final showRecurring =
                _tab == _UpcomingTab.all || _tab == _UpcomingTab.recurring;
            var itemIndex = 0;

            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  16,
                  4,
                  16,
                  36 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  _UpcomingHero(
                    bills: activeBills,
                    recurring: recurring,
                    currency: currency,
                  ),
                  const SizedBox(height: 18),
                  SegmentedButton<_UpcomingTab>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: _UpcomingTab.all,
                        label: Text('All'),
                      ),
                      ButtonSegment(
                        value: _UpcomingTab.bills,
                        label: Text('Bills'),
                      ),
                      ButtonSegment(
                        value: _UpcomingTab.recurring,
                        label: Text('Recurring'),
                      ),
                    ],
                    selected: {_tab},
                    onSelectionChanged: (selection) {
                      HapticFeedback.selectionClick();
                      setState(() => _tab = selection.first);
                    },
                  ),
                  if (showBills) ...[
                    const SizedBox(height: 22),
                    SectionHeader(
                      title: 'Upcoming bills',
                      actionLabel: 'Add bill',
                      onAction: _addBill,
                    ),
                    const SizedBox(height: 10),
                    if (activeBills.isEmpty && otherBills.isEmpty)
                      _EmptyUpcomingCard(
                        icon: AppIcons.bill(size: 22, color: scheme.accent),
                        title: 'No bills scheduled',
                        message:
                            'Add rent, utilities or subscriptions to see them here before they are due.',
                        actionLabel: 'Add your first bill',
                        onAction: _addBill,
                      )
                    else ...[
                      for (final bill in activeBills)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: StaggeredEntrance(
                            index: itemIndex++,
                            child: _BillCard(
                              bill: bill,
                              account: accountById[bill.accountId],
                              category: bill.categoryId == null
                                  ? null
                                  : categoriesById[bill.categoryId],
                              busy: _busyBills.contains(bill.billId),
                              onMarkPaid: () => _markPaid(
                                bill,
                                accountById[bill.accountId],
                              ),
                              onSkip: () => _skipBill(bill),
                              onEdit: () => _editBill(bill),
                              onTogglePaused: () => _togglePaused(bill),
                              onDelete: () => _deleteBill(bill),
                            ),
                          ),
                        ),
                      if (otherBills.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 4, bottom: 8),
                          child: Text(
                            'PAUSED & COMPLETED',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                        for (final bill in otherBills)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _BillCard(
                              bill: bill,
                              account: accountById[bill.accountId],
                              category: bill.categoryId == null
                                  ? null
                                  : categoriesById[bill.categoryId],
                              busy: false,
                              onMarkPaid: null,
                              onSkip: null,
                              onEdit: () => _editBill(bill),
                              onTogglePaused: bill.status == 'paused'
                                  ? () => _togglePaused(bill)
                                  : null,
                              onDelete: () => _deleteBill(bill),
                            ),
                          ),
                      ],
                    ],
                  ],
                  if (showRecurring) ...[
                    const SizedBox(height: 14),
                    SectionHeader(
                      title: 'Recurring',
                      actionLabel: 'Add recurring',
                      onAction: _addRecurring,
                    ),
                    const SizedBox(height: 10),
                    if (sortedRecurring.isEmpty)
                      _EmptyUpcomingCard(
                        icon: AppIcons.recurring(size: 22, color: scheme.info),
                        title: 'No recurring transactions',
                        message:
                            'Set up salary, rent or subscriptions once and post them when they run.',
                        actionLabel: 'Add recurring',
                        onAction: _addRecurring,
                      )
                    else
                      for (final rule in sortedRecurring)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: StaggeredEntrance(
                            index: itemIndex++,
                            child: _RecurringCard(
                              rule: rule,
                              account: accountById[rule.accountId],
                              category: categoriesById[rule.categoryId],
                              busy: _busyRecurring.contains(
                                rule.recurringTransactionId,
                              ),
                              onPostNow: () => _postRecurring(rule),
                              onSkip: () => _skipRecurring(rule),
                              onDelete: () => _deleteRecurring(rule),
                            ),
                          ),
                        ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _UpcomingHero extends StatelessWidget {
  const _UpcomingHero({
    required this.bills,
    required this.recurring,
    required this.currency,
  });

  final List<BillRecord> bills;
  final List<RecurringTransactionRecord> recurring;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var dueSoon = 0.0;
    var dueCount = 0;
    var overdueCount = 0;
    for (final bill in bills) {
      final due = DateTime(
        bill.nextDueDate.year,
        bill.nextDueDate.month,
        bill.nextDueDate.day,
      );
      final diff = due.difference(today).inDays;
      if (diff < 0) overdueCount++;
      if (diff <= 30) {
        dueSoon += bill.expectedAmount;
        dueCount++;
      }
    }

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
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Text(
                    'NEXT 30 DAYS',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const Spacer(),
                AppIcons.calendar(size: 20, color: Colors.white70),
              ],
            ),
            const SizedBox(height: 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                Formatters.money(dueSoon, currency: currency),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              dueCount == 0
                  ? 'No bills due in the next 30 days'
                  : '$dueCount ${dueCount == 1 ? 'bill' : 'bills'} due · ${recurring.length} recurring ${recurring.length == 1 ? 'rule' : 'rules'}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.78),
              ),
            ),
            if (overdueCount > 0) ...[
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
                        '$overdueCount overdue ${overdueCount == 1 ? 'bill' : 'bills'}',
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

class _BillCard extends StatelessWidget {
  const _BillCard({
    required this.bill,
    required this.account,
    required this.category,
    required this.busy,
    required this.onMarkPaid,
    required this.onSkip,
    required this.onEdit,
    required this.onTogglePaused,
    required this.onDelete,
  });

  final BillRecord bill;
  final Account? account;
  final Category? category;
  final bool busy;
  final VoidCallback? onMarkPaid;
  final VoidCallback? onSkip;
  final VoidCallback onEdit;
  final VoidCallback? onTogglePaused;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final due = _dueInfo(bill.nextDueDate);
    final status = bill.status;
    final isActive = status == 'active';
    final statusColor = !isActive
        ? scheme.onSurfaceVariant
        : due.overdue
        ? scheme.negative
        : due.soon
        ? scheme.warning
        : scheme.onSurfaceVariant;
    final frequency = BillFrequency.fromValue(bill.frequency);

    return AppCard(
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoryBadge(
                icon: category?.icon ?? 'bills',
                colorHex: category?.color,
                size: 36,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            bill.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (bill.autoPay)
                          Container(
                            margin: const EdgeInsets.only(left: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.infoSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Auto-pay',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.info,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (account != null) account!.accountName,
                        frequency.label,
                        if (!isActive) _statusLabel(status),
                      ].join(' · '),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                tooltip: 'Bill actions',
                icon: Icon(
                  Icons.more_horiz_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      onEdit();
                    case 'toggle':
                      onTogglePaused?.call();
                    case 'delete':
                      onDelete();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit bill'),
                  ),
                  if (onTogglePaused != null)
                    PopupMenuItem(
                      value: 'toggle',
                      child: Text(
                        status == 'paused' ? 'Resume bill' : 'Pause bill',
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete bill'),
                  ),
                ],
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
                      bill.expectedAmount,
                      currency: bill.currencyCode,
                    ),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isActive ? due.label : _statusLabel(status),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (onMarkPaid != null || onSkip != null) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: busy ? null : onMarkPaid,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: const StadiumBorder(),
                    ),
                    icon: busy
                        ? SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: scheme.onPrimary,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 17),
                    label: const Text('Mark paid'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: busy ? null : onSkip,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Skip'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _statusLabel(String status) {
    switch (status) {
      case 'paused':
        return 'Paused';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return 'Active';
    }
  }
}

class _RecurringCard extends StatelessWidget {
  const _RecurringCard({
    required this.rule,
    required this.account,
    required this.category,
    required this.busy,
    required this.onPostNow,
    required this.onSkip,
    required this.onDelete,
  });

  final RecurringTransactionRecord rule;
  final Account? account;
  final Category? category;
  final bool busy;
  final VoidCallback onPostNow;
  final VoidCallback onSkip;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final type = TransactionType.fromValue(rule.transactionType);
    final isIncome = type == TransactionType.income;
    final accent = isIncome ? scheme.positive : scheme.negative;
    final frequency = RecurringFrequency.fromValue(rule.frequency);
    final due = _dueInfo(rule.nextRunDate);
    final title = (rule.description ?? '').trim().isNotEmpty
        ? rule.description!.trim()
        : category?.categoryName ?? 'Recurring ${type.label.toLowerCase()}';
    final cadence = rule.intervalCount > 1
        ? 'Every ${rule.intervalCount} ${frequency.label.toLowerCase()}'
        : frequency.label;

    return AppCard(
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Center(
                  child: AppIcons.recurring(size: 21, color: accent),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (account != null) account!.accountName,
                        cadence,
                        type.label,
                      ].join(' · '),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                tooltip: 'Recurring actions',
                icon: Icon(
                  Icons.more_horiz_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                onSelected: (value) {
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete rule'),
                  ),
                ],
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
                    '${isIncome ? '+' : '-'}${Formatters.money(rule.amount, currency: rule.currencyCode)}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: accent,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${due.label} · ${Formatters.date(rule.nextRunDate)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: due.overdue
                          ? scheme.negative
                          : due.soon
                          ? scheme.warning
                          : scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: busy ? null : onPostNow,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: const StadiumBorder(),
                  ),
                  icon: busy
                      ? SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: scheme.onPrimary,
                          ),
                        )
                      : const Icon(Icons.bolt_rounded, size: 17),
                  label: const Text('Post now'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: busy ? null : onSkip,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: const StadiumBorder(),
                ),
                child: const Text('Skip'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyUpcomingCard extends StatelessWidget {
  const _EmptyUpcomingCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final Widget icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.primarySoft,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Center(child: icon),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      message,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(actionLabel),
            ),
          ),
        ],
      ),
    );
  }
}

class _DueInfo {
  const _DueInfo({
    required this.label,
    required this.overdue,
    required this.soon,
  });

  final String label;
  final bool overdue;
  final bool soon;
}

_DueInfo _dueInfo(DateTime rawDate) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final due = DateTime(rawDate.year, rawDate.month, rawDate.day);
  final days = due.difference(today).inDays;
  if (days < 0) {
    final overdue = -days;
    return _DueInfo(
      label: overdue == 1 ? '1d overdue' : '${overdue}d overdue',
      overdue: true,
      soon: false,
    );
  }
  if (days == 0) {
    return const _DueInfo(label: 'Due today', overdue: false, soon: true);
  }
  if (days == 1) {
    return const _DueInfo(label: 'Due tomorrow', overdue: false, soon: true);
  }
  return _DueInfo(
    label: 'Due in $days days',
    overdue: false,
    soon: days <= 7,
  );
}
