import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../models/app_user.dart';
import '../../providers/auth_providers.dart';
import '../../providers/core_providers.dart';
import '../../providers/finance_providers.dart';
import '../../providers/settings_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/primary_button.dart';

/// Profile screen: account overview, editable details, shortcuts, sign-out.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _filled = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save(int userId) async {
    setState(() => _saving = true);
    try {
      await ref
          .read(userServiceProvider)
          .updateProfile(
            userId,
            username: _nameController.text,
            phoneNumber: _phoneController.text,
          );
      ref.invalidate(profileProvider);
      if (!mounted) return;
      showAppSnackBar(context, 'Profile saved');
    } on ApiException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not save the profile. Try again.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    final error = await ref.read(authControllerProvider.notifier).signOut();
    if (!mounted) return;
    if (error != null) {
      showAppSnackBar(context, error, isError: true);
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final userState = ref.watch(profileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: userState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Text(
            error is ApiException ? error.message : 'Something went wrong.',
          ),
        ),
        data: (user) {
          if (user == null) {
            return Center(
              child: Text(
                'Not signed in',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            );
          }

          if (!_filled) {
            _nameController.text = user.username ?? '';
            _phoneController.text = user.phoneNumber ?? '';
            _filled = true;
          }

          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ProfileHeader(user: user),
                  const SizedBox(height: AppSpacing.xxl),
                  const _SectionTitle('Overview'),
                  const SizedBox(height: AppSpacing.sm),
                  const _OverviewGrid(),
                  const SizedBox(height: AppSpacing.xxl),
                  const _SectionTitle('Account details'),
                  const SizedBox(height: AppSpacing.sm),
                  _AccountDetails(user: user),
                  const SizedBox(height: AppSpacing.xxl),
                  const _SectionTitle('Edit profile'),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Name'),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(labelText: 'Phone'),
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryButton(
                    label: 'Save profile',
                    loading: _saving,
                    onPressed: () => _save(user.userId),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  const _SectionTitle('Preferences'),
                  const SizedBox(height: AppSpacing.sm),
                  const _PreferencesCard(),
                  const SizedBox(height: AppSpacing.xxl),
                  const _SectionTitle('Shortcuts'),
                  const SizedBox(height: AppSpacing.sm),
                  const _ShortcutsCard(),
                  const SizedBox(height: AppSpacing.xxl),
                  OutlinedButton.icon(
                    onPressed: _signOut,
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Sign out'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.error,
                      side: BorderSide(
                        color: scheme.error.withValues(alpha: 0.4),
                      ),
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final initials = Formatters.initials(
      user.displayName,
      fallback: user.email,
    );

    return AppCard(
      gradient: AppColors.heroGradient,
      borderRadius: BorderRadius.circular(28),
      padding: EdgeInsets.zero,
      shadow: [
        BoxShadow(
          color: AppColors.iris.withValues(alpha: 0.28),
          blurRadius: 26,
          offset: const Offset(0, 14),
          spreadRadius: -8,
        ),
      ],
      child: Stack(
        children: [
          Positioned(
            top: -46,
            right: -30,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              ),
            ),
          ),
          Positioned(
            bottom: -62,
            left: -34,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
            child: Column(
              children: [
                Container(
                  width: 86,
                  height: 86,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.38),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  user.displayName,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  user.email ?? 'No email',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    _StatusChip(
                      label: user.isVerified ? 'Verified' : 'Not verified',
                      icon: user.isVerified
                          ? Icons.verified_rounded
                          : Icons.info_outline_rounded,
                      color: scheme.positive,
                      onGradient: true,
                    ),
                    if (user.isAdmin)
                      _StatusChip(
                        label: 'Admin',
                        icon: Icons.shield_outlined,
                        color: scheme.accent,
                        onGradient: true,
                      ),
                    _StatusChip(
                      label: user.isActive
                          ? 'Active'
                          : '${_capitalize(user.status)} (inactive)',
                      icon: user.isActive
                          ? Icons.check_circle_outline_rounded
                          : Icons.pause_circle_outline_rounded,
                      color: scheme.primary,
                      onGradient: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.icon,
    required this.color,
    this.onGradient = false,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool onGradient;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = onGradient ? Colors.white : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: onGradient
            ? Colors.white.withValues(alpha: 0.16)
            : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: onGradient
            ? Border.all(color: Colors.white.withValues(alpha: 0.24))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _OverviewGrid extends ConsumerWidget {
  const _OverviewGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final currency = ref.watch(
      settingsControllerProvider.select((settings) => settings.currencyCode),
    );
    final totalBalance = ref.watch(totalBalanceProvider);
    final accountsCount =
        ref.watch(accountsControllerProvider).value?.length ?? 0;
    final transactionsCount = ref.watch(sortedTransactionsProvider).length;
    final goalsCount = ref.watch(goalsControllerProvider).value?.length ?? 0;

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AppSpacing.md,
      crossAxisSpacing: AppSpacing.md,
      childAspectRatio: 1.7,
      children: [
        _StatTile(
          label: 'Total balance',
          value: Formatters.money(totalBalance, currency: currency),
          icon: Icons.account_balance_wallet_rounded,
          color: scheme.positive,
        ),
        _StatTile(
          label: 'Accounts',
          value: '$accountsCount',
          icon: Icons.account_balance_rounded,
          color: scheme.secondary,
        ),
        _StatTile(
          label: 'Transactions',
          value: '$transactionsCount',
          icon: Icons.receipt_long_rounded,
          color: scheme.tertiary,
        ),
        _StatTile(
          label: 'Savings goals',
          value: '$goalsCount',
          icon: Icons.savings_rounded,
          color: scheme.accent,
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 17, color: color),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountDetails extends StatelessWidget {
  const _AccountDetails({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _DetailRow(
            icon: Icons.mail_outline_rounded,
            label: 'Email',
            value: user.email ?? 'Not set',
          ),
          const Divider(height: 1),
          _DetailRow(
            icon: Icons.phone_outlined,
            label: 'Phone',
            value: user.phoneNumber ?? 'Not set',
          ),
          const Divider(height: 1),
          _DetailRow(
            icon: Icons.badge_outlined,
            label: 'Role',
            value: _capitalize(user.role),
          ),
          const Divider(height: 1),
          _DetailRow(
            icon: Icons.verified_user_outlined,
            label: 'Account status',
            value: _capitalize(user.status),
          ),
          const Divider(height: 1),
          _DetailRow(
            icon: Icons.tag_rounded,
            label: 'Member ID',
            value: '#${user.userId}',
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: scheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.md),
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreferencesCard extends ConsumerWidget {
  const _PreferencesCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final currency = settings.currency;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _LinkTile(
            icon: Icons.dark_mode_outlined,
            title: 'Theme',
            subtitle: _capitalize(settings.themeMode.name),
            onTap: () => context.push('/settings/theme'),
          ),
          const Divider(height: 1),
          _LinkTile(
            icon: Icons.attach_money_rounded,
            title: 'Currency',
            subtitle: '${currency.code} (${currency.symbol})',
            onTap: () => context.push('/settings/theme'),
          ),
          const Divider(height: 1),
          _LinkTile(
            icon: Icons.notifications_outlined,
            title: 'Notifications',
            subtitle: settings.notificationsEnabled ? 'On' : 'Off',
            onTap: () {
              ref
                  .read(settingsControllerProvider.notifier)
                  .setNotificationsEnabled(!settings.notificationsEnabled);
              showAppSnackBar(
                context,
                settings.notificationsEnabled
                    ? 'Notifications turned off'
                    : 'Notifications turned on',
              );
            },
            trailing: Switch(
              value: settings.notificationsEnabled,
              onChanged: (value) {
                ref
                    .read(settingsControllerProvider.notifier)
                    .setNotificationsEnabled(value);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ShortcutsCard extends StatelessWidget {
  const _ShortcutsCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _LinkTile(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Accounts',
            subtitle: 'Manage wallets, bank accounts and cards',
            onTap: () => context.push('/accounts'),
          ),
          const Divider(height: 1),
          _LinkTile(
            icon: Icons.category_outlined,
            title: 'Categories',
            subtitle: 'Organize income and expense categories',
            onTap: () => context.push('/categories'),
          ),
          const Divider(height: 1),
          _LinkTile(
            icon: Icons.savings_outlined,
            title: 'Budgets & goals',
            subtitle: 'Track spending limits and savings targets',
            onTap: () => context.go('/budgets'),
          ),
          const Divider(height: 1),
          _LinkTile(
            icon: Icons.delete_outline_rounded,
            title: 'Delete account',
            subtitle: 'Permanently remove your data',
            onTap: () => context.push('/settings/delete'),
          ),
        ],
      ),
    );
  }
}

class _LinkTile extends StatelessWidget {
  const _LinkTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon, color: scheme.primary),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing:
          trailing ??
          Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
      onTap: onTap,
    );
  }
}

String _capitalize(String value) {
  final text = value.trim();
  if (text.isEmpty) return value;
  return '${text[0].toUpperCase()}${text.substring(1)}';
}
