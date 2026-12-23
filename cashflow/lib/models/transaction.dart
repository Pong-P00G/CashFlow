import 'package:equatable/equatable.dart';

import '../core/utils/json_utils.dart';
import 'enums.dart';

/// A single transaction record. The API spells the table `transections`.
class TransactionModel extends Equatable {
  const TransactionModel({
    required this.id,
    required this.userId,
    required this.accountId,
    required this.categoryId,
    this.destinationAccountId,
    required this.type,
    required this.amount,
    required this.currencyCode,
    required this.paymentMethod,
    required this.transactionDate,
    this.description,
    this.merchantName,
    this.status = TransactionStatus.posted,
    this.note,
    this.locationName,
  });

  final int id;
  final int userId;
  final int accountId;
  final int categoryId;
  final int? destinationAccountId;
  final TransactionType type;
  final double amount;
  final String currencyCode;
  final PaymentMethod paymentMethod;
  final DateTime transactionDate;
  final String? description;
  final String? merchantName;
  final TransactionStatus status;
  final String? note;
  final String? locationName;

  String get title {
    final text = description?.trim();
    if (text != null && text.isNotEmpty) return text;
    final merchant = merchantName?.trim();
    if (merchant != null && merchant.isNotEmpty) return merchant;
    return type.label;
  }

  /// Signed change to the total balance. Transfers move money between
  /// accounts, so they do not change the total.
  double get signedAmount {
    switch (type) {
      case TransactionType.income:
        return amount;
      case TransactionType.expense:
        return -amount;
      case TransactionType.transfer:
        return 0;
    }
  }

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: asInt(json['transection_id']),
      userId: asInt(json['user_id']),
      accountId: asInt(json['account_id']),
      categoryId: asInt(json['category_id']),
      destinationAccountId: asIntOrNull(json['destination_account_id']),
      type: TransactionType.fromValue(json['transection_type']),
      amount: asDouble(json['amount']),
      currencyCode: asString(json['currency_code'], fallback: 'USD'),
      paymentMethod: PaymentMethod.fromValue(json['payment_method']),
      transactionDate: asDateTime(json['transaction_date']),
      description: asStringOrNull(json['description']),
      merchantName: asStringOrNull(json['merchant_name']),
      status: TransactionStatus.fromValue(json['status']),
      note: asStringOrNull(json['note']),
      locationName: asStringOrNull(json['location_name']),
    );
  }

  TransactionInput toInput() {
    return TransactionInput(
      accountId: accountId,
      categoryId: categoryId,
      destinationAccountId: destinationAccountId,
      type: type,
      amount: amount,
      currencyCode: currencyCode,
      paymentMethod: paymentMethod,
      transactionDate: transactionDate,
      description: description,
      merchantName: merchantName,
      status: status,
      note: note,
      locationName: locationName,
    );
  }

  @override
  List<Object?> get props => [
    id,
    userId,
    accountId,
    categoryId,
    destinationAccountId,
    type,
    amount,
    currencyCode,
    paymentMethod,
    transactionDate,
    description,
    merchantName,
    status,
    note,
    locationName,
  ];
}

/// Fields sent to POST/PATCH `/transections`.
class TransactionInput {
  const TransactionInput({
    required this.accountId,
    required this.categoryId,
    this.destinationAccountId,
    required this.type,
    required this.amount,
    required this.currencyCode,
    required this.paymentMethod,
    required this.transactionDate,
    this.description,
    this.merchantName,
    this.status = TransactionStatus.posted,
    this.note,
    this.locationName,
  });

  final int accountId;
  final int categoryId;
  final int? destinationAccountId;
  final TransactionType type;
  final double amount;
  final String currencyCode;
  final PaymentMethod paymentMethod;
  final DateTime transactionDate;
  final String? description;
  final String? merchantName;
  final TransactionStatus status;
  final String? note;
  final String? locationName;

  Map<String, dynamic> toJson() {
    return {
      'account_id': accountId,
      'category_id': categoryId,
      'destination_account_id': type == TransactionType.transfer
          ? destinationAccountId
          : null,
      'transection_type': type.value,
      'amount': amount,
      'currency_code': currencyCode,
      'payment_method': paymentMethod.value,
      'transaction_date': transactionDate.toUtc().toIso8601String(),
      'description': _clean(description),
      'merchant_name': _clean(merchantName),
      'status': status.value,
      'note': _clean(note),
      'location_name': _clean(locationName),
    };
  }

  static String? _clean(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }
}
