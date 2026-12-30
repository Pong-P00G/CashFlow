import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/language/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../providers/settings_providers.dart';
import '../../widgets/app_card.dart';

/// Appearance settings: Light / Dark / System preview cards and the app-wide
/// Reduce motion preference.
class ThemeCurrencyScreen extends ConsumerWidget {
  const ThemeCurrencyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.theme)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          36 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Text(
            l10n.appearanceHint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _ThemePreviewCard(
            label: l10n.light,
            hint: l10n.lightPreviewHint,
            mode: ThemeMode.light,
            selected: settings.themeMode == ThemeMode.light,
            onTap: () {
              HapticFeedback.selectionClick();
              controller.setThemeMode(ThemeMode.light);
            },
          ),
          const SizedBox(height: 10),
          _ThemePreviewCard(
            label: l10n.dark,
            hint: l10n.darkPreviewHint,
            mode: ThemeMode.dark,
            selected: settings.themeMode == ThemeMode.dark,
            onTap: () {
              HapticFeedback.selectionClick();
              controller.setThemeMode(ThemeMode.dark);
            },
          ),
          const SizedBox(height: 10),
          _ThemePreviewCard(
            label: l10n.system,
            hint: l10n.systemPreviewHint,
            mode: ThemeMode.system,
            selected: settings.themeMode == ThemeMode.system,
            onTap: () {
              HapticFeedback.selectionClick();
              controller.setThemeMode(ThemeMode.system);
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primarySoft,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.motion_photos_off_outlined,
                      size: 20,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.reduceMotion,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.reduceMotionHint,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Switch(
                  value: settings.reduceMotion,
                  onChanged: (value) {
                    HapticFeedback.selectionClick();
                    controller.setReduceMotion(value);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemePreviewCard extends StatelessWidget {
  const _ThemePreviewCard({
    required this.label,
    required this.hint,
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String hint;
  final ThemeMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = mode == ThemeMode.dark;
    final isSystem = mode == ThemeMode.system;

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(12),
        borderSide: BorderSide(
          color: selected ? scheme.primary : scheme.outline,
          width: selected ? 1.8 : 1,
        ),
        shadow: selected
            ? [
                BoxShadow(
                  color: scheme.softShadow,
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                  spreadRadius: -10,
                ),
              ]
            : const [],
        child: Row(
          children: [
            _PreviewThumb(isDark: isDark, isSystem: isSystem),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? scheme.primary : Colors.transparent,
                border: Border.all(
                  color: selected ? scheme.primary : scheme.outline,
                  width: 1.5,
                ),
              ),
              child: selected
                  ? Icon(Icons.check_rounded, size: 15, color: scheme.onPrimary)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewThumb extends StatelessWidget {
  const _PreviewThumb({required this.isDark, required this.isSystem});

  final bool isDark;
  final bool isSystem;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (isSystem) {
      return Container(
        width: 76,
        height: 54,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            Expanded(child: _MiniScreen(dark: false)),
            Expanded(child: _MiniScreen(dark: true)),
          ],
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 76,
        height: 54,
        child: _MiniScreen(dark: isDark),
      ),
    );
  }
}

class _MiniScreen extends StatelessWidget {
  const _MiniScreen({required this.dark});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    final background = dark ? AppColors.darkBackground : AppColors.cream;
    final card = dark ? AppColors.darkSurface : AppColors.lightSurface;
    final ink = dark ? AppColors.darkInk : AppColors.ink;
    final accent = dark ? AppColors.irisBright : AppColors.iris;
    return Container(
      color: background,
      padding: const EdgeInsets.all(7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 4,
            decoration: BoxDecoration(
              color: ink.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 5),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: ink.withValues(alpha: 0.12),
                ),
              ),
              padding: const EdgeInsets.all(4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 26,
                    height: 5,
                    decoration: BoxDecoration(
                      color: ink.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(width: 3),
                      Container(
                        width: 10,
                        height: 5,
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
