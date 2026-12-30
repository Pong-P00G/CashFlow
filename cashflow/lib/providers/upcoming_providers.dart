import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_exception.dart';
import '../models/enums.dart';
import '../models/transaction.dart';
import '../models/upcoming.dart';
import '../models/workspace.dart';
import '../services/upcoming_service.dart';
import 'auth_providers.dart';
import 'core_providers.dart';
import 'finance_providers.dart';
import 'settings_providers.dart';

final upcomingServiceProvider = Provider<UpcomingService>((ref) {
  return UpcomingService(ref.watch(apiClientProvider));
});

/// Recorded bill payments for the payment history screen.
final billPaymentsControllerProvider =
    AsyncNotifierProvider<BillPaymentsController, List<BillPaymentRecord>>(
      BillPaymentsController.new,
    );

class BillPaymentsController extends AsyncNotifier<List<BillPaymentRecord>> {
  UpcomingService get _service => ref.read(upcomingServiceProvider);

  @override
  Future<List<BillPaymentRecord>> build() async {
    if (ref.watch(currentFirebaseUserProvider) == null) return const [];
    return _service.listBillPayments();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_service.listBillPayments);
  }
}

/// Bills and bill payments for the signed-in user.
final billsControllerProvider =
    AsyncNotifierProvider<BillsController, List<BillRecord>>(
      BillsController.new,
    );

class BillsController extends AsyncNotifier<List<BillRecord>> {
  UpcomingService get _service => ref.read(upcomingServiceProvider);

  @override
  Future<List<BillRecord>> build() async {
    if (ref.watch(currentFirebaseUserProvider) == null) return const [];
    return _service.listBills();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_service.listBills);
  }

  Future<BillRecord> create({
    required String name,
    required double expectedAmount,
    required String currencyCode,
    required int accountId,
    required BillFrequency frequency,
    required DateTime nextDueDate,
    int? categoryId,
    DateTime? endDate,
    bool autoPay = false,
    int reminderDaysBefore = 3,
    String? notes,
  }) async {
    final created = await _service.createBill(
      name: name,
      expectedAmount: expectedAmount,
      currencyCode: currencyCode,
      accountId: accountId,
      frequency: frequency,
      nextDueDate: nextDueDate,
      categoryId: categoryId,
      endDate: endDate,
      autoPay: autoPay,
      reminderDaysBefore: reminderDaysBefore,
      notes: notes,
    );
    state = AsyncData([...state.value ?? const <BillRecord>[], created]);
    return created;
  }

  Future<BillRecord> updateBill(int billId, Map<String, dynamic> fields) async {
    final updated = await _service.updateBill(billId, fields);
    _replace(updated);
    return updated;
  }

  Future<void> setStatus(BillRecord bill, String status) async {
    final updated = await _service.updateBill(bill.billId, {'status': status});
    _replace(updated);
  }

  Future<void> delete(BillRecord bill) async {
    await _service.deleteBill(bill.billId);
    final current = state.value ?? const <BillRecord>[];
    state = AsyncData(
      current.where((item) => item.billId != bill.billId).toList(),
    );
  }

  /// Moves the next due date forward without creating a transaction.
  Future<void> skip(BillRecord bill) async {
    final due = DateTime(
      bill.nextDueDate.year,
      bill.nextDueDate.month,
      bill.nextDueDate.day,
    );
    final updated = await _service.updateBill(
      bill.billId,
      _advanceFields(bill, due),
    );
    _replace(updated);
  }

  /// Payload that advances a bill one cycle while respecting the API's
  /// `end_date >= next_due_date` constraint.
  Map<String, dynamic> _advanceFields(BillRecord bill, DateTime due) {
    final next = BillFrequency.fromValue(bill.frequency).advance(due);
    final beyondEnd = bill.endDate != null && next.isAfter(bill.endDate!);
    final finished = bill.frequency == 'once' || beyondEnd;
    return {
      if (!beyondEnd) 'next_due_date': _dateOnly(next),
      if (finished) 'status': 'completed',
    };
  }

  /// Records a payment for the current cycle, posts the matching expense
  /// transaction and advances the next due date.
  ///
  /// The deterministic idempotency key prevents duplicate payments when the
  /// action is retried for the same bill cycle.
  Future<TransactionModel> markPaid(BillRecord bill, {int? categoryId}) async {
    final resolvedCategoryId = bill.categoryId ?? categoryId ?? _fallbackCategoryId();
    if (resolvedCategoryId == null) {
      throw const ApiException(
        'Add an expense category before recording this bill.',
        type: ApiErrorType.validation,
      );
    }
    final now = DateTime.now();
    final due = DateTime(
      bill.nextDueDate.year,
      bill.nextDueDate.month,
      bill.nextDueDate.day,
    );
    final key =
        'bill-${bill.billId}-${due.year}'
        '${due.month.toString().padLeft(2, '0')}'
        '${due.day.toString().padLeft(2, '0')}';

    BillPaymentRecord? payment;
    TransactionModel? transaction;
    try {
      payment = await _service.createBillPayment(
        billId: bill.billId,
        dueDate: due,
        amount: bill.expectedAmount,
        currencyCode: bill.currencyCode,
        idempotencyKey: key,
        status: 'pending',
      );
      transaction = await ref
          .read(transactionsControllerProvider.notifier)
          .create(
            TransactionInput(
              accountId: bill.accountId,
              categoryId: resolvedCategoryId,
              type: TransactionType.expense,
              amount: bill.expectedAmount,
              currencyCode: bill.currencyCode,
              paymentMethod: bill.autoPay
                  ? PaymentMethod.bankTransfer
                  : PaymentMethod.other,
              transactionDate: now,
              description: bill.name,
              merchantName: bill.name,
              note: 'Bill payment for ${_dateOnly(due)}',
            ),
          );
      await _service.updateBillPayment(payment.billPaymentId, {
        'status': 'success',
        'transaction_id': transaction.id,
        'paid_at': now.toUtc().toIso8601String(),
        'confirmation_code': 'CF-${transaction.id}',
      });
      final updated = await _service.updateBill(
        bill.billId,
        _advanceFields(bill, due),
      );
      _replace(updated);
      ref.invalidate(billPaymentsControllerProvider);
      return transaction;
    } catch (error) {
      // Best-effort rollback so a failed payment never leaves a stray
      // transaction or pending bill-payment row behind.
      if (payment != null) {
        try {
          await _service.deleteBillPayment(payment.billPaymentId);
        } catch (_) {
          // Ignore cleanup failures; the original error is more useful.
        }
      }
      if (transaction != null) {
        try {
          await ref
              .read(transactionsControllerProvider.notifier)
              .delete(transaction.id);
        } catch (_) {
          // Ignore cleanup failures.
        }
      }
      if (error is ApiException && error.statusCode == 409) {
        await refresh();
        throw const ApiException(
          'This bill cycle is already recorded. The list has been refreshed.',
          type: ApiErrorType.conflict,
        );
      }
      rethrow;
    }
  }

  int? _fallbackCategoryId() {
    final categories =
        ref.read(categoriesControllerProvider).value ?? const [];
    for (final category in categories) {
      if (category.categoryType == CategoryType.expense &&
          !category.isArchived) {
        return category.categoryId;
      }
    }
    return null;
  }

  void _replace(BillRecord updated) {
    final current = state.value ?? const <BillRecord>[];
    state = AsyncData([
      for (final item in current)
        if (item.billId == updated.billId) updated else item,
    ]);
  }

  static String _dateOnly(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }
}

/// Active bills that are overdue or inside their own reminder window.
///
/// Drives the in-app reminder banner on Home; returns an empty list when the
/// user has turned notifications off in Settings.
final dueRemindersProvider = Provider<List<BillRecord>>((ref) {
  final notificationsEnabled = ref
      .watch(settingsControllerProvider)
      .notificationsEnabled;
  if (!notificationsEnabled) return const [];
  final bills =
      ref.watch(billsControllerProvider).value ?? const <BillRecord>[];
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final reminders = bills.where((bill) {
    if (bill.status != 'active') return false;
    final due = DateTime(
      bill.nextDueDate.year,
      bill.nextDueDate.month,
      bill.nextDueDate.day,
    );
    final days = due.difference(today).inDays;
    return days < 0 || days <= bill.reminderDaysBefore;
  }).toList()..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
  return reminders;
});

/// Recurring income and expense rules.
final recurringControllerProvider =
    AsyncNotifierProvider<RecurringController, List<RecurringTransactionRecord>>(
      RecurringController.new,
    );

class RecurringController
    extends AsyncNotifier<List<RecurringTransactionRecord>> {
  UpcomingService get _service => ref.read(upcomingServiceProvider);

  @override
  Future<List<RecurringTransactionRecord>> build() async {
    if (ref.watch(currentFirebaseUserProvider) == null) return const [];
    return _service.listRecurring();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_service.listRecurring);
  }

  Future<RecurringTransactionRecord> create({
    required int accountId,
    required int categoryId,
    required TransactionType type,
    required double amount,
    required String currencyCode,
    required RecurringFrequency frequency,
    required DateTime nextRunDate,
    int intervalCount = 1,
    DateTime? endDate,
    String? description,
  }) async {
    final created = await _service.createRecurring(
      accountId: accountId,
      categoryId: categoryId,
      transactionType: type.value,
      amount: amount,
      currencyCode: currencyCode,
      frequency: frequency.value,
      nextRunDate: nextRunDate,
      startDate: nextRunDate,
      intervalCount: intervalCount,
      endDate: endDate,
      description: description,
    );
    state = AsyncData([
      ...state.value ?? const <RecurringTransactionRecord>[],
      created,
    ]);
    return created;
  }

  Future<void> delete(RecurringTransactionRecord rule) async {
    await _service.deleteRecurring(rule.recurringTransactionId);
    final current = state.value ?? const <RecurringTransactionRecord>[];
    state = AsyncData(
      current
          .where(
            (item) =>
                item.recurringTransactionId != rule.recurringTransactionId,
          )
          .toList(),
    );
  }

  Future<void> skip(RecurringTransactionRecord rule) async {
    final next = RecurringFrequency.fromValue(
      rule.frequency,
    ).advance(rule.nextRunDate, interval: rule.intervalCount);
    final updated = await _service.updateRecurring(
      rule.recurringTransactionId,
      {'next_run_date': next.toUtc().toIso8601String()},
    );
    _replace(updated);
  }

  /// Posts the next occurrence as a real transaction and advances the rule.
  Future<TransactionModel> recordNow(RecurringTransactionRecord rule) async {
    final type = TransactionType.fromValue(rule.transactionType);
    final transaction = await ref
        .read(transactionsControllerProvider.notifier)
        .create(
          TransactionInput(
            accountId: rule.accountId,
            categoryId: rule.categoryId,
            type: type,
            amount: rule.amount,
            currencyCode: rule.currencyCode,
            paymentMethod: PaymentMethod.other,
            transactionDate: DateTime.now(),
            description: rule.description?.trim().isNotEmpty == true
                ? rule.description!.trim()
                : 'Recurring ${type.label.toLowerCase()}',
            note: 'Recurring transaction',
          ),
        );
    final next = RecurringFrequency.fromValue(
      rule.frequency,
    ).advance(rule.nextRunDate, interval: rule.intervalCount);
    final updated = await _service.updateRecurring(
      rule.recurringTransactionId,
      {'next_run_date': next.toUtc().toIso8601String()},
    );
    _replace(updated);
    return transaction;
  }

  void _replace(RecurringTransactionRecord updated) {
    final current = state.value ?? const <RecurringTransactionRecord>[];
    state = AsyncData([
      for (final item in current)
        if (item.recurringTransactionId == updated.recurringTransactionId)
          updated
        else
          item,
    ]);
  }
}
