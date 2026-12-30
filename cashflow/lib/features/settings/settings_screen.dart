import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/icons/app_icons.dart';
import '../../core/language/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_providers.dart';
import '../../providers/settings_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/sign_out_dialog.dart';

/// Settings screen: profile summary, appearance, currency, management and
/// account actions.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showSignOutDialog(context);
    if (!confirmed || !context.mounted) return;
    final error = await ref.read(authControllerProvider.notifier).signOut();
    if (!context.mounted) return;
    if (error != null) {
      showAppSnackBar(context, error, isError: true);
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsControllerProvider);
    final profile = ref.watch(profileProvider).value;
    final name = profile?.displayName ?? l10n.yourProfile;
    final email = profile?.email ?? l10n.managePersonalDetails;
    final initials = Formatters.initials(
      profile?.username,
      fallback: profile?.email,
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
        children: [
          AppCard(
            gradient: AppColors.heroGradient,
            borderRadius: BorderRadius.circular(26),
            padding: const EdgeInsets.all(17),
            onTap: () => context.push('/profile'),
            shadow: [
              BoxShadow(
                color: AppColors.iris.withValues(alpha: 0.24),
                blurRadius: 24,
                offset: const Offset(0, 12),
                spreadRadius: -8,
              ),
            ],
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.34),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.76),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: AppIcons.chevronRight(size: 16, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionLabel(l10n.preferences),
          const SizedBox(height: 8),
          AppCard(
            borderRadius: BorderRadius.circular(24),
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SettingsTile(
                  icon: AppIcons.palette(size: 18, color: scheme.accent),
                  iconBackground: scheme.primarySoft,
                  title: l10n.appearance,
                  subtitle: _themeLabel(settings.themeMode, l10n),
                  onTap: () => context.push('/settings/theme'),
                ),
                _SettingsDivider(color: scheme.outlineVariant),
                _SettingsTile(
                  icon: AppIcons.language(size: 18, color: scheme.onSurface),
                  iconBackground: scheme.primarySoft,
                  title: l10n.language,
                  subtitle: settings.language.nativeName,
                  onTap: () => context.push('/settings/language'),
                ),
                _SettingsDivider(color: scheme.outlineVariant),
                _SettingsTile(
                  icon: AppIcons.wallet(size: 18, color: scheme.positive),
                  iconBackground: scheme.positiveSoft,
                  title: l10n.currency,
                  subtitle:
                      '${settings.currencyCode} · ${settings.currency.name}',
                  onTap: () => context.push('/settings/currency'),
                ),
                _SettingsDivider(color: scheme.outlineVariant),
                _SettingsTile(
                  icon: AppIcons.bell(size: 18, color: scheme.warning),
                  iconBackground: scheme.warningSoft,
                  title: l10n.notifications,
                  subtitle: l10n.notificationsHint,
                  onTap: () => ref
                      .read(settingsControllerProvider.notifier)
                      .setNotificationsEnabled(!settings.notificationsEnabled),
                  trailing: Switch(
                    value: settings.notificationsEnabled,
                    onChanged: (value) => ref
                        .read(settingsControllerProvider.notifier)
                        .setNotificationsEnabled(value),
                  ),
                ),
                _SettingsDivider(color: scheme.outlineVariant),
                _SettingsTile(
                  icon: AppIcons.shield(size: 18, color: scheme.info),
                  iconBackground: scheme.infoSoft,
                  title: l10n.devices,
                  subtitle: l10n.devicesHint,
                  onTap: () => context.push('/settings/devices'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionLabel(l10n.manage),
          const SizedBox(height: 8),
          AppCard(
            borderRadius: BorderRadius.circular(24),
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SettingsTile(
                  icon: AppIcons.account(size: 18, color: scheme.info),
                  iconBackground: scheme.infoSoft,
                  title: l10n.accounts,
                  subtitle: l10n.manageAccounts,
                  onTap: () => context.push('/accounts'),
                ),
                _SettingsDivider(color: scheme.outlineVariant),
                _SettingsTile(
                  icon: AppIcons.category(size: 18, color: scheme.accent),
                  iconBackground: scheme.accentSoft,
                  title: l10n.categories,
                  subtitle: l10n.categoriesHint,
                  onTap: () => context.push('/categories'),
                ),
                _SettingsDivider(color: scheme.outlineVariant),
                _SettingsTile(
                  icon: AppIcons.plan(size: 18, color: scheme.positive),
                  iconBackground: scheme.positiveSoft,
                  title: l10n.budgetsAndGoals,
                  subtitle: l10n.budgetsAndGoalsHint,
                  onTap: () => context.go('/budgets'),
                ),
                _SettingsDivider(color: scheme.outlineVariant),
                _SettingsTile(
                  icon: AppIcons.store(size: 18, color: scheme.accent),
                  iconBackground: scheme.accentSoft,
                  title: l10n.merchants,
                  subtitle: l10n.merchantsHint,
                  onTap: () => context.push('/merchants'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionLabel(l10n.account),
          const SizedBox(height: 8),
          AppCard(
            borderRadius: BorderRadius.circular(24),
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SettingsTile(
                  icon: AppIcons.profile(size: 18, color: scheme.info),
                  iconBackground: scheme.infoSoft,
                  title: l10n.profile,
                  subtitle: l10n.nameAndPhone,
                  onTap: () => context.push('/profile'),
                ),
                _SettingsDivider(color: scheme.outlineVariant),
                _SettingsTile(
                  icon: AppIcons.delete(size: 18, color: scheme.negative),
                  iconBackground: scheme.negativeSoft,
                  title: l10n.deleteAccount,
                  subtitle: l10n.removeData,
                  titleColor: scheme.negative,
                  onTap: () => context.push('/settings/delete'),
                ),
                _SettingsDivider(color: scheme.outlineVariant),
                _SettingsTile(
                  icon: AppIcons.logout(size: 18, color: scheme.negative),
                  iconBackground: scheme.negativeSoft,
                  title: l10n.signOut,
                  subtitle: l10n.signOutDevice,
                  onTap: () => _signOut(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Center(
            child: Text(
              l10n.footer,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _themeLabel(ThemeMode mode, AppLocalizations l10n) {
    switch (mode) {
      case ThemeMode.dark:
        return l10n.darkMode;
      case ThemeMode.light:
        return l10n.lightMode;
      case ThemeMode.system:
        return l10n.systemDefault;
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.iconBackground,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.titleColor,
    this.trailing,
  });

  final Widget icon;
  final Color iconBackground;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? titleColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: icon,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: titleColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing ??
                  AppIcons.chevronRight(
                    size: 16,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 66),
      child: Divider(
        height: 1,
        thickness: 1,
        color: color.withValues(alpha: 0.8),
      ),
    );
  }
}
