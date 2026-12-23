import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/currency.dart';
import '../../providers/settings_providers.dart';
import '../../widgets/primary_button.dart';

/// Theme and currency settings screen.
class ThemeCurrencyScreen extends ConsumerWidget {
  const ThemeCurrencyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final settings = ref.watch(settingsControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Theme & Currency')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Theme mode',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _ThemeChip(
                    label: 'Light',
                    isSelected: settings.themeMode == ThemeMode.light,
                    onSelected: () => ref.read(settingsControllerProvider.notifier).setThemeMode(ThemeMode.light),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ThemeChip(
                    label: 'Dark',
                    isSelected: settings.themeMode == ThemeMode.dark,
                    onSelected: () => ref.read(settingsControllerProvider.notifier).setThemeMode(ThemeMode.dark),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ThemeChip(
                    label: 'System',
                    isSelected: settings.themeMode == ThemeMode.system,
                    onSelected: () => ref.read(settingsControllerProvider.notifier).setThemeMode(ThemeMode.system),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),
            Text(
              'Currency',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final currency in AppCurrency.supported)
                  _CurrencyChip(
                    currency: currency,
                    isSelected: settings.currencyCode == currency.code,
                    onSelected: () => ref.read(settingsControllerProvider.notifier).setCurrency(currency.code),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeChip extends ConsumerWidget {
  const _ThemeChip({
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final selected = isSelected;
    final scheme = theme.colorScheme;

    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: scheme.primarySoft,
      checkmarkColor: scheme.onPrimary,
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }
}

class _CurrencyChip extends ConsumerWidget {
  const _CurrencyChip({
    required this.currency,
    required this.isSelected,
    required this.onSelected,
  });

  final AppCurrency currency;
  final bool isSelected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selected = isSelected;

    return FilterChip(
      label: Text('${currency.symbol} ${currency.code}'),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: selected ? theme.colorScheme.primary : null,
      checkmarkColor: scheme.onPrimary,
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }
}