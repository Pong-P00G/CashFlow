import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/language/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/currency.dart';
import '../../providers/settings_providers.dart';

/// Theme and currency settings screen.
class ThemeCurrencyScreen extends ConsumerWidget {
  const ThemeCurrencyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsControllerProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.themeAndCurrency)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          36 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Text(l10n.themeMode, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _OptionChip(
                  label: l10n.light,
                  isSelected: settings.themeMode == ThemeMode.light,
                  onSelected: () => ref
                      .read(settingsControllerProvider.notifier)
                      .setThemeMode(ThemeMode.light),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _OptionChip(
                  label: l10n.dark,
                  isSelected: settings.themeMode == ThemeMode.dark,
                  onSelected: () => ref
                      .read(settingsControllerProvider.notifier)
                      .setThemeMode(ThemeMode.dark),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _OptionChip(
                  label: l10n.system,
                  isSelected: settings.themeMode == ThemeMode.system,
                  onSelected: () => ref
                      .read(settingsControllerProvider.notifier)
                      .setThemeMode(ThemeMode.system),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text(l10n.currency, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final currency in AppCurrency.supported)
                _OptionChip(
                  label: '${currency.symbol} ${currency.code}',
                  isSelected: settings.currencyCode == currency.code,
                  onSelected: () => ref
                      .read(settingsControllerProvider.notifier)
                      .setCurrency(currency.code),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(),
      selectedColor: scheme.primarySoft,
      checkmarkColor: scheme.onSurface,
      showCheckmark: false,
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        color: isSelected ? scheme.onSurface : scheme.onSurfaceVariant,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }
}
