import '../core/utils/json_utils.dart';

/// Tag row from `/tags`.
class TagRecord {
  const TagRecord({required this.tagId, required this.tagName, this.color});

  final int tagId;
  final String tagName;
  final String? color;

  factory TagRecord.fromJson(Map<String, dynamic> json) {
    return TagRecord(
      tagId: asInt(json['tag_id']),
      tagName: asString(json['tag_name']),
      color: asStringOrNull(json['color']),
    );
  }
}

/// Merchant row from `/merchants`.
class MerchantRecord {
  const MerchantRecord({
    required this.merchantId,
    required this.name,
    this.website,
    this.phone,
    this.email,
    this.notes,
    this.isActive = true,
  });

  final int merchantId;
  final String name;
  final String? website;
  final String? phone;
  final String? email;
  final String? notes;
  final bool isActive;

  factory MerchantRecord.fromJson(Map<String, dynamic> json) {
    return MerchantRecord(
      merchantId: asInt(json['merchant_id']),
      name: asString(json['name']),
      website: asStringOrNull(json['website']),
      phone: asStringOrNull(json['phone']),
      email: asStringOrNull(json['email']),
      notes: asStringOrNull(json['notes']),
      isActive: asBool(json['is_active'], fallback: true),
    );
  }
}

/// Currency row from `/currencies`.
class CurrencyRecord {
  const CurrencyRecord({
    required this.currencyId,
    required this.code,
    required this.name,
    this.symbol,
    this.decimalPlaces = 2,
  });

  final int currencyId;
  final String code;
  final String name;
  final String? symbol;
  final int decimalPlaces;

  factory CurrencyRecord.fromJson(Map<String, dynamic> json) {
    return CurrencyRecord(
      currencyId: asInt(json['currency_id']),
      code: asString(json['code']),
      name: asString(json['name']),
      symbol: asStringOrNull(json['symbol']),
      decimalPlaces: asInt(json['decimal_places'], fallback: 2),
    );
  }
}

/// Recurring transaction row from `/recurring-transactions`.
class RecurringTransactionRecord {
  const RecurringTransactionRecord({
    required this.recurringTransactionId,
    required this.categoryId,
    required this.accountId,
    required this.transactionType,
    required this.amount,
    required this.currencyCode,
    required this.frequency,
    required this.nextRunDate,
    required this.startDate,
    this.intervalCount = 1,
    this.description,
    this.endDate,
  });

  final int recurringTransactionId;
  final int categoryId;
  final int accountId;
  final String transactionType;
  final double amount;
  final String currencyCode;
  final String frequency;
  final int intervalCount;
  final DateTime nextRunDate;
  final DateTime startDate;
  final DateTime? endDate;
  final String? description;

  factory RecurringTransactionRecord.fromJson(Map<String, dynamic> json) {
    return RecurringTransactionRecord(
      recurringTransactionId: asInt(json['recurring_transaction_id']),
      categoryId: asInt(json['category_id']),
      accountId: asInt(json['account_id']),
      transactionType: asString(json['transaction_type']),
      amount: asDouble(json['amount']),
      currencyCode: asString(json['currency_code'], fallback: 'USD'),
      frequency: asString(json['frequency']),
      intervalCount: asInt(json['interval_count'], fallback: 1),
      nextRunDate: asDateTime(json['next_run_date']),
      startDate: asDateTime(json['start_date']),
      endDate: asDateTimeOrNull(json['end_date']),
      description: asStringOrNull(json['description']),
    );
  }
}

/// Bill row from `/bills`.
class BillRecord {
  const BillRecord({
    required this.billId,
    required this.name,
    required this.expectedAmount,
    required this.currencyCode,
    required this.accountId,
    required this.frequency,
    required this.nextDueDate,
    this.status = 'active',
    this.autoPay = false,
    this.merchantId,
    this.categoryId,
    this.description,
    this.notes,
    this.endDate,
    this.reminderDaysBefore = 3,
  });

  final int billId;
  final String name;
  final double expectedAmount;
  final String currencyCode;
  final int accountId;
  final String frequency;
  final DateTime nextDueDate;
  final String status;
  final bool autoPay;
  final int? merchantId;
  final int? categoryId;
  final String? description;
  final String? notes;
  final DateTime? endDate;
  final int reminderDaysBefore;

  factory BillRecord.fromJson(Map<String, dynamic> json) {
    return BillRecord(
      billId: asInt(json['bill_id']),
      name: asString(json['name']),
      expectedAmount: asDouble(json['expected_amount']),
      currencyCode: asString(json['currency_code'], fallback: 'USD'),
      accountId: asInt(json['account_id']),
      frequency: asString(json['frequency']),
      nextDueDate: asDateTime(json['next_due_date']),
      status: asString(json['status'], fallback: 'active'),
      autoPay: asBool(json['auto_pay']),
      merchantId: asIntOrNull(json['merchant_id']),
      categoryId: asIntOrNull(json['category_id']),
      description: asStringOrNull(json['description']),
      notes: asStringOrNull(json['notes']),
      endDate: asDateTimeOrNull(json['end_date']),
      reminderDaysBefore: asInt(json['reminder_days_before'], fallback: 3),
    );
  }
}

/// Bill payment row from `/bill-payments`.
class BillPaymentRecord {
  const BillPaymentRecord({
    required this.billPaymentId,
    required this.billId,
    required this.dueDate,
    required this.amount,
    required this.currencyCode,
    this.status = 'pending',
    this.idempotencyKey,
    this.transactionId,
    this.confirmationCode,
    this.paidAt,
    this.notes,
  });

  final int billPaymentId;
  final int billId;
  final DateTime dueDate;
  final double amount;
  final String currencyCode;
  final String status;
  final String? idempotencyKey;
  final int? transactionId;
  final String? confirmationCode;
  final DateTime? paidAt;
  final String? notes;

  factory BillPaymentRecord.fromJson(Map<String, dynamic> json) {
    return BillPaymentRecord(
      billPaymentId: asInt(json['bill_payment_id']),
      billId: asInt(json['bill_id']),
      dueDate: asDateTime(json['due_date']),
      amount: asDouble(json['amount']),
      currencyCode: asString(json['currency_code'], fallback: 'USD'),
      status: asString(json['status'], fallback: 'pending'),
      idempotencyKey: asStringOrNull(json['idempotency_key']),
      transactionId: asIntOrNull(json['transaction_id']),
      confirmationCode: asStringOrNull(json['confirmation_code']),
      paidAt: asDateTimeOrNull(json['paid_at']),
      notes: asStringOrNull(json['notes']),
    );
  }
}

/// Goal contribution row from `/goal-contributions`.
class GoalContributionRecord {
  const GoalContributionRecord({
    required this.goalContributionId,
    required this.goalId,
    required this.contributionAmount,
    required this.contributionDate,
    this.isSuccessful = true,
    this.transactionId,
    this.note,
  });

  final int goalContributionId;
  final int goalId;
  final double contributionAmount;
  final DateTime contributionDate;
  final bool isSuccessful;
  final int? transactionId;
  final String? note;

  factory GoalContributionRecord.fromJson(Map<String, dynamic> json) {
    return GoalContributionRecord(
      goalContributionId: asInt(json['goal_contribution_id']),
      goalId: asInt(json['goal_id']),
      contributionAmount: asDouble(json['contribution_amount']),
      contributionDate: asDateTime(json['contribution_date']),
      isSuccessful: asBool(json['is_successful'], fallback: true),
      transactionId: asIntOrNull(json['transaction_id']),
      note: asStringOrNull(json['note']),
    );
  }
}

/// Row from `/budget-categories`.
class BudgetCategoryRecord {
  const BudgetCategoryRecord({
    required this.budgetCategoryId,
    required this.budgetId,
    required this.categoryId,
  });

  final int budgetCategoryId;
  final int budgetId;
  final int categoryId;

  factory BudgetCategoryRecord.fromJson(Map<String, dynamic> json) {
    return BudgetCategoryRecord(
      budgetCategoryId: asInt(json['budget_category_id']),
      budgetId: asInt(json['budget_id']),
      categoryId: asInt(json['category_id']),
    );
  }
}

/// Row from `/transaction-tags`.
class TransactionTagRecord {
  const TransactionTagRecord({
    required this.transactionTagId,
    required this.transactionId,
    required this.tagId,
  });

  final int transactionTagId;
  final int transactionId;
  final int tagId;

  factory TransactionTagRecord.fromJson(Map<String, dynamic> json) {
    return TransactionTagRecord(
      transactionTagId: asInt(json['transaction_tag_id']),
      transactionId: asInt(json['transaction_id']),
      tagId: asInt(json['tag_id']),
    );
  }
}

/// Row from `/transaction-attachments`.
class TransactionAttachmentRecord {
  const TransactionAttachmentRecord({
    required this.attachmentId,
    required this.transactionId,
    required this.storageKey,
    required this.fileName,
    this.mimeType,
    this.fileSizeBytes,
  });

  final int attachmentId;
  final int transactionId;
  final String storageKey;
  final String fileName;
  final String? mimeType;
  final int? fileSizeBytes;

  factory TransactionAttachmentRecord.fromJson(Map<String, dynamic> json) {
    return TransactionAttachmentRecord(
      attachmentId: asInt(json['attachment_id']),
      transactionId: asInt(json['transaction_id']),
      storageKey: asString(json['storage_key']),
      fileName: asString(json['file_name']),
      mimeType: asStringOrNull(json['mime_type']),
      fileSizeBytes: asIntOrNull(json['file_size_bytes']),
    );
  }
}

/// Row from `/transaction-receipts`.
class TransactionReceiptRecord {
  const TransactionReceiptRecord({
    required this.receiptId,
    required this.transactionId,
    required this.storageKey,
    required this.fileName,
    this.mimeType,
    this.fileSizeBytes,
    this.uploadedAt,
  });

  final int receiptId;
  final int transactionId;
  final String storageKey;
  final String fileName;
  final String? mimeType;
  final int? fileSizeBytes;
  final DateTime? uploadedAt;

  factory TransactionReceiptRecord.fromJson(Map<String, dynamic> json) {
    return TransactionReceiptRecord(
      receiptId: asInt(json['receipt_id']),
      transactionId: asInt(json['transaction_id']),
      storageKey: asString(json['storage_key']),
      fileName: asString(json['file_name']),
      mimeType: asStringOrNull(json['mime_type']),
      fileSizeBytes: asIntOrNull(json['file_size_bytes']),
      uploadedAt: asDateTimeOrNull(json['uploaded_at']),
    );
  }
}

/// Device row from `/devices`.
class DeviceRecord {
  const DeviceRecord({
    required this.deviceId,
    required this.deviceName,
    required this.platform,
    this.isActive = true,
    this.lastSeenAt,
  });

  final int deviceId;
  final String deviceName;
  final String platform;
  final bool isActive;
  final DateTime? lastSeenAt;

  factory DeviceRecord.fromJson(Map<String, dynamic> json) {
    return DeviceRecord(
      deviceId: asInt(json['device_id']),
      deviceName: asString(json['device_name']),
      platform: asString(json['platform']),
      isActive: asBool(json['is_active'], fallback: true),
      lastSeenAt: asDateTimeOrNull(json['last_seen_at']),
    );
  }
}

/// Avatar row from `/user-avatars`.
class UserAvatarRecord {
  const UserAvatarRecord({
    required this.avatarId,
    required this.userId,
    required this.url,
  });

  final int avatarId;
  final int userId;
  final String url;

  factory UserAvatarRecord.fromJson(Map<String, dynamic> json) {
    return UserAvatarRecord(
      avatarId: asInt(json['avatar_id']),
      userId: asInt(json['user_id']),
      url: asString(json['url']),
    );
  }
}
