import 'package:material_ui/material_ui.dart';

/// Maps stored icon keys (strings like `restaurant`) to Material icons.
class IconUtils {
  IconUtils._();

  static const Map<String, IconData> categoryIcons = {
    'restaurant': Icons.restaurant_rounded,
    'groceries': Icons.local_grocery_store_rounded,
    'shopping': Icons.shopping_bag_rounded,
    'transport': Icons.directions_car_rounded,
    'home': Icons.home_rounded,
    'bills': Icons.receipt_long_rounded,
    'health': Icons.favorite_rounded,
    'entertainment': Icons.movie_rounded,
    'education': Icons.school_rounded,
    'travel': Icons.flight_rounded,
    'salary': Icons.work_rounded,
    'gift': Icons.card_giftcard_rounded,
    'savings': Icons.savings_rounded,
    'transfer': Icons.swap_horiz_rounded,
    'coffee': Icons.local_cafe_rounded,
    'investment': Icons.trending_up_rounded,
    'crypto': Icons.currency_bitcoin_rounded,
    'debt': Icons.request_quote_rounded,
    'subscription': Icons.autorenew_rounded,
    'other': Icons.category_rounded,
  };

  static IconData category(String? key) {
    if (key == null) return Icons.category_rounded;
    final lower = key.toLowerCase();
    if (categoryIcons.containsKey(lower)) return categoryIcons[lower]!;
    // Support Material icon names passed by other clients.
    for (final entry in categoryIcons.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }
    return Icons.category_rounded;
  }
}
