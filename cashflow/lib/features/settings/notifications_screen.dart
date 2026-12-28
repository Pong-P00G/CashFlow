import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/icons/app_icons.dart';
import '../../core/language/app_localizations.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../models/account.dart';
import '../../models/upcoming.dart';
import '../../models/workspace.dart';
import '../../providers/finance_providers.dart';
import '../../providers/settings_providers.dart';
import '../../providers/upcoming_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_header.dart';
import '../../core/theme/app_spacing.dart';

/// Bill reminders and overdue items.
///
/// Shows active bills inside their reminder window or already overdue, driven
/// by [dueRemindersProvider], which returns an empty list when the user has
/// turned notifications off in Settings.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final Set<int> _busyBills = <int>{};

  Future<void> _refresh() async {
    await ref.read(billsControllerProvider.notifier).refresh();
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsControllerProvider);
    final accounts =
        ref.watch(accountsControllerProvider).value ?? const <Account>[];
    final accountById = {for (final item in accounts) item.accountId: item};
    final reminders = ref.watch(dueRemindersProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notifications),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            28 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!settings.notificationsEnabled) ...[
                AppCard(
                  borderRadius: BorderRadius.circular(20),
                  color: scheme.warningSoft,
                  borderSide: BorderSide.none,
                  shadow: const <BoxShadow>[],
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      AppIcons.warning(
                        size: 20,
                        color: AppColors.amber,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Notifications are off',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Turn on bill and budget reminders in Settings '
                              'to see upcoming and overdue items here.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: PrimaryButton(
                    label: 'Turn on notifications',
                    icon: Icons.notifications_rounded,
                    onPressed: () => ref
                        .read(settingsControllerProvider.notifier)
                        .setNotificationsEnabled(true),
                  ),
                ),
                const SizedBox(height: 24),
              ],
              SectionHeader(
                title: l10n.notifications,
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              ),
              if (reminders.isEmpty)
                EmptyState(
                  icon: AppIcons.bell(
                    size: 34,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: 'No upcoming reminders',
                  message:
                      settings.notificationsEnabled
                          ? 'Bills due soon or overdue will appear here.'
                          : 'Turn on notifications to see reminders.',
                  actionLabel: 'Add a bill',
                  onAction: () => context.push('/upcoming'),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: reminders.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final bill = reminders[index];
                    final account = accountById[bill.accountId];
                    final due = _dueInfo(bill.nextDueDate);
                    return _ReminderRow(
                      bill: bill,
                      account: account,
                      due: due,
                      busy: _busyBills.contains(bill.billId),
                      onMarkPaid: () => _markPaid(bill, account),
                      onSkip: () => _skipBill(bill),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One bill reminder row with mark paid / skip actions.
class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.bill,
    required this.account,
    required this.due,
    required this.busy,
    required this.onMarkPaid,
    required this.onSkip,
  });

  final BillRecord bill;
  final Account? account;
  final _DueInfo due;
  final bool busy;
  final VoidCallback onMarkPaid;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      borderRadius: BorderRadius.circular(22),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoryBadge(
                icon: 'bills',
                colorHex: '#E4612C',
                size: 44,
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
                        bill.frequency,
                        if (due.overdue) 'Overdue',
                      ].where((e) => e.isNotEmpty).join(' · '),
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
              Flexible(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: (due.overdue ? scheme.negative : AppColors.amberDeep)
                          .withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      due.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: due.overdue ? scheme.negative : AppColors.amberDeep,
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
              const SizedBox(width: 8),
            ],
          ),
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
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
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
      ),
    );
  }
}

/// Due-date info for a reminder row.
class _DueInfo {
  const _DueInfo({
    required this.label,
    required this.overdue,
  });

  final String label;
  final bool overdue;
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
    );
  }
  if (days == 0) {
    return const _DueInfo(label: 'Due today', overdue: false);
  }
  if (days == 1) {
    return const _DueInfo(label: 'Due tomorrow', overdue: false);
  }
  return _DueInfo(label: 'Due in $days days', overdue: false);
}
