import 'package:equatable/equatable.dart';

/// Category of a portfolio holding.
enum InvestmentType {
  stock('stock', 'Stock'),
  crypto('crypto', 'Crypto'),
  fund('fund', 'Fund'),
  other('other', 'Other');

  const InvestmentType(this.value, this.label);

  final String value;
  final String label;

  /// Bundled SVG glyph key resolved through `AppIcons.categoryFor`.
  String get iconAsset =>
      this == InvestmentType.crypto ? 'crypto' : 'investment';

  static InvestmentType fromValue(dynamic value) {
    final text = value?.toString();
    for (final item in values) {
      if (item.value == text) return item;
    }
    return InvestmentType.stock;
  }
}

/// A single holding in the local investment portfolio.
class InvestmentModel extends Equatable {
  const InvestmentModel({
    required this.id,
    required this.ticker,
    required this.name,
    required this.type,
    required this.shares,
    required this.buyPrice,
    required this.currentPrice,
    required this.currency,
    required this.addedDate,
    this.note,
  });

  final String id;
  final String ticker;
  final String name;
  final InvestmentType type;
  final double shares;
  final double buyPrice;
  final double currentPrice;
  final String currency;
  final DateTime addedDate;
  final String? note;

  /// Current market value of the position.
  double get marketValue => shares * currentPrice;

  /// Amount originally invested.
  double get costBasis => shares * buyPrice;

  /// Unrealized profit or loss in the holding's currency.
  double get gainLoss => (currentPrice - buyPrice) * shares;

  /// Unrealized gain/loss as a ratio of the cost basis (0.25 = +25%).
  double get gainLossPercent =>
      buyPrice <= 0 ? 0 : (currentPrice - buyPrice) / buyPrice;

  InvestmentModel copyWith({
    String? ticker,
    String? name,
    InvestmentType? type,
    double? shares,
    double? buyPrice,
    double? currentPrice,
    String? currency,
    DateTime? addedDate,
    String? note,
  }) {
    return InvestmentModel(
      id: id,
      ticker: ticker ?? this.ticker,
      name: name ?? this.name,
      type: type ?? this.type,
      shares: shares ?? this.shares,
      buyPrice: buyPrice ?? this.buyPrice,
      currentPrice: currentPrice ?? this.currentPrice,
      currency: currency ?? this.currency,
      addedDate: addedDate ?? this.addedDate,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ticker': ticker,
      'name': name,
      'type': type.value,
      'shares': shares,
      'buyPrice': buyPrice,
      'currentPrice': currentPrice,
      'currency': currency,
      'addedDate': addedDate.toIso8601String(),
      'note': note,
    };
  }

  factory InvestmentModel.fromJson(Map<String, dynamic> json) {
    return InvestmentModel(
      id: (json['id'] ?? '').toString(),
      ticker: (json['ticker'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      type: InvestmentType.fromValue(json['type']),
      shares: _asDouble(json['shares']),
      buyPrice: _asDouble(json['buyPrice']),
      currentPrice: _asDouble(json['currentPrice']),
      currency: (json['currency'] ?? 'USD').toString(),
      addedDate:
          DateTime.tryParse((json['addedDate'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      note: json['note']?.toString(),
    );
  }

  static double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  @override
  List<Object?> get props => [
    id,
    ticker,
    name,
    type,
    shares,
    buyPrice,
    currentPrice,
    currency,
    addedDate,
    note,
  ];
}
