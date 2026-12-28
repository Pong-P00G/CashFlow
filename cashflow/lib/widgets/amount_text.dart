import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';
import '../core/utils/formatters.dart';
import '../models/enums.dart';

/// Money value with tabular figures and semantic color.
///
/// Income is green with a plus sign, expense is red with a minus sign,
/// transfers use the indigo accent. Plain values are green when positive and
/// red when negative.
class AmountText extends StatelessWidget {
  const AmountText({
    super.key,
    required this.amount,
    this.currency = 'USD',
    this.type,
    this.style,
    this.alwaysShowSign = false,
  });

  final double amount;
  final String currency;
  final TransactionType? type;
  final TextStyle? style;
  final bool alwaysShowSign;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    var display = amount;
    var showSign = alwaysShowSign;
    Color color;

    switch (type) {
      case TransactionType.income:
        display = amount.abs();
        showSign = true;
        color = scheme.positive;
      case TransactionType.expense:
        display = -amount.abs();
        color = scheme.negative;
      case TransactionType.transfer:
        display = amount.abs();
        color = scheme.accent;
      case null:
        if (amount < 0) {
          color = scheme.negative;
        } else if (amount > 0 && alwaysShowSign) {
          color = scheme.positive;
        } else {
          color = scheme.onSurface;
        }
    }

    final baseStyle = style ?? theme.textTheme.titleMedium;
    final effective = baseStyle?.copyWith(
      color: color,
      fontWeight: baseStyle.fontWeight ?? FontWeight.w600,
      fontFamily: AppTypography.fontFamily,
      fontFeatures: AppTypography.tabularFigures,
    );

    return Text(
      Formatters.money(display, currency: currency, alwaysShowSign: showSign),
      style: effective,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
