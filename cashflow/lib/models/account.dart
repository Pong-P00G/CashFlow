import 'package:equatable/equatable.dart';

import '../core/utils/json_utils.dart';
import 'enums.dart';

/// Money account (wallet, bank account, card, ...).
class Account extends Equatable {
  const Account({
    required this.accountId,
    required this.accountName,
    required this.accountType,
    required this.currencyCode,
    this.openingBalance = 0,
    this.color,
    this.icon,
    this.isArchived = false,
  });

  final int accountId;
  final String accountName;
  final AccountType accountType;
  final String currencyCode;
  final double openingBalance;
  final String? color;
  final String? icon;
  final bool isArchived;

  factory Account.fromJson(Map<String, dynamic> json) {
    return Account(
      accountId: asInt(json['account_id']),
      accountName: asString(json['account_name']),
      accountType: AccountType.fromValue(json['account_type']),
      currencyCode: asString(json['currency_code'], fallback: 'USD'),
      openingBalance: asDouble(json['opening_balance']),
      color: asStringOrNull(json['color']),
      icon: asStringOrNull(json['icon']),
      isArchived: asBool(json['is_archived']),
    );
  }

  @override
  List<Object?> get props => [
    accountId,
    accountName,
    accountType,
    currencyCode,
    openingBalance,
    color,
    icon,
    isArchived,
  ];
}
