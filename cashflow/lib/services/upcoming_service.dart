import '../core/network/api_client.dart';
import '../core/utils/json_utils.dart';
import '../models/upcoming.dart';
import '../models/workspace.dart';

/// REST calls for bills, bill payments and recurring transactions.
class UpcomingService {
  UpcomingService(this._api);

  final ApiClient _api;

  static const _listQuery = {'skip': 0, 'limit': 500};

  static String _dateOnly(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  Future<List<BillRecord>> listBills() async {
    final data = await _api.get('/bills', query: _listQuery);
    return asMapList(data).map(BillRecord.fromJson).toList();
  }

  Future<List<BillPaymentRecord>> listBillPayments() async {
    final data = await _api.get('/bill-payments', query: _listQuery);
    return asMapList(data).map(BillPaymentRecord.fromJson).toList();
  }

  Future<BillRecord> createBill({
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
    String? description,
  }) async {
    final data = await _api.post(
      '/bills',
      data: {
        'name': name.trim(),
        'expected_amount': expectedAmount,
        'currency_code': currencyCode,
        'account_id': accountId,
        'category_id': ?categoryId,
        'frequency': frequency.value,
        'next_due_date': _dateOnly(nextDueDate),
        'end_date': ?(endDate == null ? null : _dateOnly(endDate)),
        'auto_pay': autoPay,
        'reminder_days_before': reminderDaysBefore,
        'notes': _clean(notes),
        'description': _clean(description),
      },
    );
    return BillRecord.fromJson(asMap(data));
  }

  Future<BillRecord> updateBill(int billId, Map<String, dynamic> fields) async {
    final data = await _api.patch('/bills/$billId', data: fields);
    return BillRecord.fromJson(asMap(data));
  }

  Future<void> deleteBill(int billId) async {
    await _api.delete('/bills/$billId');
  }

  Future<BillPaymentRecord> createBillPayment({
    required int billId,
    required DateTime dueDate,
    required double amount,
    required String currencyCode,
    required String idempotencyKey,
    String status = 'pending',
    int? transactionId,
    DateTime? paidAt,
    String? confirmationCode,
    String? notes,
  }) async {
    final data = await _api.post(
      '/bill-payments',
      data: {
        'bill_id': billId,
        'due_date': _dateOnly(dueDate),
        'amount': amount,
        'currency_code': currencyCode,
        'status': status,
        'idempotency_key': idempotencyKey,
        'transaction_id': ?transactionId,
        'paid_at': ?paidAt?.toUtc().toIso8601String(),
        'confirmation_code': ?_clean(confirmationCode),
        'notes': ?_clean(notes),
      },
    );
    return BillPaymentRecord.fromJson(asMap(data));
  }

  Future<BillPaymentRecord> updateBillPayment(
    int paymentId,
    Map<String, dynamic> fields,
  ) async {
    final data = await _api.patch('/bill-payments/$paymentId', data: fields);
    return BillPaymentRecord.fromJson(asMap(data));
  }

  Future<void> deleteBillPayment(int paymentId) async {
    await _api.delete('/bill-payments/$paymentId');
  }

  Future<List<RecurringTransactionRecord>> listRecurring() async {
    final data = await _api.get('/recurring-transactions', query: _listQuery);
    return asMapList(data).map(RecurringTransactionRecord.fromJson).toList();
  }

  Future<RecurringTransactionRecord> createRecurring({
    required int accountId,
    required int categoryId,
    required String transactionType,
    required double amount,
    required String currencyCode,
    required String frequency,
    required DateTime nextRunDate,
    required DateTime startDate,
    int intervalCount = 1,
    DateTime? endDate,
    String? description,
  }) async {
    final data = await _api.post(
      '/recurring-transactions',
      data: {
        'account_id': accountId,
        'category_id': categoryId,
        'transaction_type': transactionType,
        'amount': amount,
        'currency_code': currencyCode,
        'frequency': frequency,
        'interval_count': intervalCount,
        'next_run_date': nextRunDate.toUtc().toIso8601String(),
        'start_date': startDate.toUtc().toIso8601String(),
        'end_date': ?endDate?.toUtc().toIso8601String(),
        'description': ?_clean(description),
      },
    );
    return RecurringTransactionRecord.fromJson(asMap(data));
  }

  Future<RecurringTransactionRecord> updateRecurring(
    int recurringId,
    Map<String, dynamic> fields,
  ) async {
    final data = await _api.patch(
      '/recurring-transactions/$recurringId',
      data: fields,
    );
    return RecurringTransactionRecord.fromJson(asMap(data));
  }

  Future<void> deleteRecurring(int recurringId) async {
    await _api.delete('/recurring-transactions/$recurringId');
  }

  static String? _clean(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }
}
