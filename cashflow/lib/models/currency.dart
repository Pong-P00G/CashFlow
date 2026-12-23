import 'package:equatable/equatable.dart';

/// A supported currency for display and settings.
class AppCurrency extends Equatable {
  const AppCurrency(this.code, this.name, this.symbol, this.decimalPlaces);

  final String code;
  final String name;
  final String symbol;
  final int decimalPlaces;

  static const usd = AppCurrency('USD', 'US Dollar', r'$', 2);
  static const eur = AppCurrency('EUR', 'Euro', '€', 2);
  static const khr = AppCurrency('KHR', 'Cambodian Riel', '៛', 0);

  static const supported = <AppCurrency>[usd, eur, khr];

  static AppCurrency byCode(String? code) {
    final normalized = (code ?? '').toUpperCase();
    for (final item in supported) {
      if (item.code == normalized) return item;
    }
    return usd;
  }

  @override
  List<Object?> get props => [code];
}
