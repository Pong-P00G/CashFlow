import 'dart:convert';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/language/app_localizations.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../models/app_user.dart';
import '../../providers/auth_providers.dart';
import '../../providers/core_providers.dart';
import '../../providers/finance_providers.dart';
import '../../providers/report_providers.dart';
import '../../providers/settings_providers.dart';
import '../../providers/workspace_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/sign_out_dialog.dart';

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
  bool _savingAvatar = false;
  String _savedName = '';
  String _savedPhone = '';

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onFieldChanged);
    _phoneController.addListener(_onFieldChanged);
  }

  @override
  void dispose() {
    _nameController.removeListener(_onFieldChanged);
    _phoneController.removeListener(_onFieldChanged);
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasChanges =>
      _nameController.text.trim() != _savedName ||
      _phoneController.text.trim() != _savedPhone;

  void _fillControllers(AppUser user) {
    if (_filled) return;
    _savedName = (user.username ?? '').trim();
    _savedPhone = (user.phoneNumber ?? '').trim();
    _nameController.text = _savedName;
    _phoneController.text = _savedPhone;
    _filled = true;
  }

  Future<void> _refresh() async {
    ref.invalidate(profileProvider);
    try {
      await Future.wait([
        ref.read(profileProvider.future),
        ref.read(accountsControllerProvider.notifier).refresh(),
        ref.read(transactionsControllerProvider.notifier).refresh(),
        ref.read(goalsControllerProvider.notifier).refresh(),
        ref.read(workspaceControllerProvider.notifier).refresh(),
      ]);
    } catch (_) {
      // profileProvider exposes the error and the screen shows a retry action.
    }
  }

  Future<void> _save(int userId) async {
    if (_saving || !_hasChanges) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      final updated = await ref
          .read(userServiceProvider)
          .updateProfile(
            userId,
            username: _nameController.text,
            phoneNumber: _phoneController.text,
          );
      if (!mounted) return;
      final name = (updated.username ?? '').trim();
      final phone = (updated.phoneNumber ?? '').trim();
      _savedName = name;
      _savedPhone = phone;
      if (_nameController.text != name) {
        _nameController.text = name;
      }
      if (_phoneController.text != phone) {
        _phoneController.text = phone;
      }
      ref.invalidate(profileProvider);
      showAppSnackBar(context, l10n.profileSaved);
    } on ApiException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        l10n.profileSaveFailed, isError: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openAvatarSheet(int userId, String? avatarUrl) async {
    if (_savingAvatar) return;
    final l10n = AppLocalizations.of(context);
    final hasAvatar = avatarUrl != null && avatarUrl.trim().isNotEmpty;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.changePhoto),
              onTap: () => Navigator.of(sheetContext).pop('change'),
            ),
            if (hasAvatar)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: Text(l10n.removePhoto),
                onTap: () => Navigator.of(sheetContext).pop('remove'),
              ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'change') {
      await _pickAvatar(userId);
    } else if (action == 'remove') {
      await _removeAvatar(userId);
    }
  }

  Future<void> _pickAvatar(int userId) async {
    if (_savingAvatar) return;
    final l10n = AppLocalizations.of(context);
    XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, l10n.photoSaveFailed, isError: true);
      return;
    }
    if (picked == null || !mounted) return;
    setState(() => _savingAvatar = true);
    try {
      final bytes = await picked.readAsBytes();
      final dataUrl =
          'data:${_imageMimeType(picked)};base64,${base64Encode(bytes)}';
      await ref.read(userServiceProvider).saveAvatar(userId, dataUrl);
      ref.invalidate(avatarProvider);
      if (!mounted) return;
      showAppSnackBar(context, l10n.photoUpdated);
    } on ApiException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, l10n.photoSaveFailed, isError: true);
    } finally {
      if (mounted) setState(() => _savingAvatar = false);
    }
  }

  Future<void> _removeAvatar(int userId) async {
    if (_savingAvatar) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _savingAvatar = true);
    try {
      await ref.read(userServiceProvider).deleteAvatar(userId);
      ref.invalidate(avatarProvider);
      if (!mounted) return;
      showAppSnackBar(context, l10n.photoRemoved);
    } on ApiException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, l10n.photoSaveFailed, isError: true);
    } finally {
      if (mounted) setState(() => _savingAvatar = false);
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showSignOutDialog(context);
    if (!confirmed || !mounted) return;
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
    final l10n = AppLocalizations.of(context);
    final userState = ref.watch(profileProvider);
    final avatarUrl = ref.watch(avatarProvider).value?.url;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.back,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
        ),
        title: Text(l10n.profile),
        actions: [
          IconButton(
            tooltip: l10n.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: userState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline_rounded, size: 40, color: scheme.error),
                const SizedBox(height: AppSpacing.md),
                Text(
                  error is ApiException
                      ? error.message
                      : l10n.somethingWentWrong,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                OutlinedButton(
                  onPressed: () => ref.invalidate(profileProvider),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
        data: (user) {
          if (user == null) {
            return Center(
              child: Text(
                l10n.notSignedIn,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            );
          }

          _fillControllers(user);

          return RefreshIndicator(
            onRefresh: _refresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ProfileHeader(
                    user: user,
                    avatarUrl: avatarUrl,
                    savingAvatar: _savingAvatar,
                    onTapAvatar: () => _openAvatarSheet(user.userId, avatarUrl),
                  ),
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
                  _EditProfileCard(
                    nameController: _nameController,
                    phoneController: _phoneController,
                    hasChanges: _hasChanges,
                    saving: _saving,
                    onSave: () => _save(user.userId),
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
  const _ProfileHeader({
    required this.user,
    required this.avatarUrl,
    required this.savingAvatar,
    required this.onTapAvatar,
  });

  final AppUser user;
  final String? avatarUrl;
  final bool savingAvatar;
  final VoidCallback onTapAvatar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final initials = Formatters.initials(
      user.displayName,
      fallback: user.email,
    );
    final avatarImage = _avatarImage(avatarUrl);
    final initialsView = Center(
      child: Text(
        initials,
        style: theme.textTheme.headlineSmall?.copyWith(
          color: scheme.onPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Tooltip(
            message: l10n.changePhoto,
            child: GestureDetector(
              onTap: savingAvatar ? null : onTapAvatar,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: avatarImage == null
                        ? initialsView
                        : Image(
                            image: avatarImage,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => initialsView,
                          ),
                  ),
                  if (savingAvatar)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: Colors.black38,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: scheme.surface, width: 2),
                      ),
                      child: Icon(
                        Icons.photo_camera_rounded,
                        size: 15,
                        color: scheme.onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            user.displayName,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            user.email ?? 'No email',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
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
                color: user.isVerified
                    ? scheme.positive
                    : scheme.onSurfaceVariant,
              ),
              if (user.isAdmin)
                _StatusChip(
                  label: 'Admin',
                  icon: Icons.shield_outlined,
                  color: scheme.accent,
                ),
              _StatusChip(
                label: user.isActive
                    ? 'Active'
                    : '${_capitalize(user.status)} (inactive)',
                icon: user.isActive
                    ? Icons.check_circle_outline_rounded
                    : Icons.pause_circle_outline_rounded,
                color: user.isActive
                    ? scheme.primary
                    : scheme.onSurfaceVariant,
              ),
            ],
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
  }) : onGradient = false;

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
            : color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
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
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _OverviewGrid extends ConsumerWidget {
  const _OverviewGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final currency = ref.watch(
      settingsControllerProvider.select((settings) => settings.currencyCode),
    );
    final totalBalance = ref.watch(totalBalanceProvider);
    final summary = ref.watch(currentMonthSummaryProvider);
    final accountsCount =
        ref.watch(accountsControllerProvider).value?.length ?? 0;
    final transactionsCount = ref.watch(sortedTransactionsProvider).length;
    final goalsCount = ref.watch(goalsControllerProvider).value?.length ?? 0;

    final tiles = [
      _StatTile(
        label: l10n.totalBalance,
        value: Formatters.money(totalBalance, currency: currency),
        icon: Icons.account_balance_wallet_rounded,
        color: scheme.positive,
      ),
      _StatTile(
        label: l10n.incomeThisMonth,
        value: Formatters.money(summary.income, currency: currency),
        icon: Icons.south_west_rounded,
        color: scheme.positive,
      ),
      _StatTile(
        label: l10n.spentThisMonth,
        value: Formatters.money(summary.expense, currency: currency),
        icon: Icons.north_east_rounded,
        color: scheme.negative,
      ),
      _StatTile(
        label: l10n.savingsGoals,
        value: '$goalsCount',
        icon: Icons.savings_rounded,
        color: scheme.accent,
      ),
      _StatTile(
        label: l10n.accounts,
        value: '$accountsCount',
        icon: Icons.account_balance_rounded,
        color: scheme.secondary,
      ),
      _StatTile(
        label: l10n.transactions,
        value: '$transactionsCount',
        icon: Icons.receipt_long_rounded,
        color: scheme.tertiary,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = (constraints.maxWidth - AppSpacing.md) / 2;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final tile in tiles)
              SizedBox(width: tileWidth, child: tile),
          ],
        );
      },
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
        mainAxisSize: MainAxisSize.min,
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
          const SizedBox(height: AppSpacing.sm),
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
    final l10n = AppLocalizations.of(context);
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _DetailRow(
            icon: Icons.mail_outline_rounded,
            label: l10n.email,
            value: user.email ?? l10n.notSet,
          ),
          const Divider(height: 1),
          _DetailRow(
            icon: Icons.phone_outlined,
            label: l10n.phone,
            value: user.phoneNumber ?? l10n.notSet,
          ),
          const Divider(height: 1),
          _DetailRow(
            icon: Icons.badge_outlined,
            label: l10n.role,
            value: _roleLabel(user.role, l10n),
          ),
          const Divider(height: 1),
          _DetailRow(
            icon: Icons.verified_user_outlined,
            label: l10n.accountStatus,
            value: _statusLabel(user.status, l10n),
          ),
          const Divider(height: 1),
          _DetailRow(
            icon: Icons.tag_rounded,
            label: l10n.memberId,
            value: '#${user.userId}',
          ),
          if (user.createdAt != null) ...[
            const Divider(height: 1),
            _DetailRow(
              icon: Icons.event_outlined,
              label: l10n.memberSince,
              value: Formatters.date(user.createdAt!),
            ),
          ],
          if (user.lastLogin != null) ...[
            const Divider(height: 1),
            _DetailRow(
              icon: Icons.login_rounded,
              label: l10n.lastSignIn,
              value: Formatters.date(user.lastLogin!),
            ),
          ],
        ],
      ),
    );
  }
}

class _EditProfileCard extends StatelessWidget {
  const _EditProfileCard({
    required this.nameController,
    required this.phoneController,
    required this.hasChanges,
    required this.saving,
    required this.onSave,
  });

  final TextEditingController nameController;
  final TextEditingController phoneController;
  final bool hasChanges;
  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final hasName = nameController.text.trim().isNotEmpty;
    final hasPhone = phoneController.text.trim().isNotEmpty;
    final completed = (hasName ? 1 : 0) + (hasPhone ? 1 : 0);
    final completion = completed / 2;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (completed < 2) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.profileCompletion,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  Formatters.percent(completion),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              child: LinearProgressIndicator(
                value: completion,
                minHeight: 5,
                backgroundColor: scheme.primarySoft,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.profileCompletionHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          TextFormField(
            controller: nameController,
            decoration: InputDecoration(
              labelText: l10n.name,
              prefixIcon: const Icon(Icons.person_outline_rounded),
            ),
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: phoneController,
            decoration: InputDecoration(
              labelText: l10n.phone,
              prefixIcon: const Icon(Icons.phone_outlined),
            ),
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.telephoneNumber],
            onFieldSubmitted: (_) {
              if (hasChanges && !saving) onSave();
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 15,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  l10n.emailLocked,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: l10n.saveProfile,
            loading: saving,
            onPressed: hasChanges ? onSave : null,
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
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsControllerProvider);
    final currency = settings.currency;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _LinkTile(
            icon: Icons.palette_outlined,
            title: l10n.theme,
            subtitle: _themeLabel(settings.themeMode, l10n),
            onTap: () => context.push('/settings/theme'),
          ),
          const Divider(height: 1),
          _LinkTile(
            icon: Icons.language_rounded,
            title: l10n.language,
            subtitle: settings.language.nativeName,
            onTap: () => context.push('/settings/language'),
          ),
          const Divider(height: 1),
          _LinkTile(
            icon: Icons.payments_outlined,
            title: l10n.currency,
            subtitle: '${currency.code} · ${currency.name}',
            onTap: () => context.push('/settings/currency'),
          ),
          const Divider(height: 1),
          _LinkTile(
            icon: Icons.notifications_outlined,
            title: l10n.notifications,
            subtitle: l10n.notificationsHint,
            onTap: () {
              ref
                  .read(settingsControllerProvider.notifier)
                  .setNotificationsEnabled(!settings.notificationsEnabled);
              showAppSnackBar(
                context,
                settings.notificationsEnabled
                    ? l10n.notificationsTurnedOff
                    : l10n.notificationsTurnedOn,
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
    final l10n = AppLocalizations.of(context);
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _LinkTile(
            icon: Icons.account_balance_wallet_outlined,
            title: l10n.accounts,
            subtitle: l10n.manageAccounts,
            onTap: () => context.push('/accounts'),
          ),
          const Divider(height: 1),
          _LinkTile(
            icon: Icons.category_outlined,
            title: l10n.categories,
            subtitle: l10n.categoriesHint,
            onTap: () => context.push('/categories'),
          ),
          const Divider(height: 1),
          _LinkTile(
            icon: Icons.savings_outlined,
            title: l10n.budgetsAndGoals,
            subtitle: l10n.budgetsAndGoalsHint,
            onTap: () => context.go('/budgets'),
          ),
          const Divider(height: 1),
          _LinkTile(
            icon: Icons.delete_outline_rounded,
            title: l10n.deleteAccount,
            subtitle: l10n.removeData,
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

String _themeLabel(ThemeMode mode, AppLocalizations l10n) {
  switch (mode) {
    case ThemeMode.dark:
      return l10n.dark;
    case ThemeMode.light:
      return l10n.light;
    case ThemeMode.system:
      return l10n.system;
  }
}

String _roleLabel(String role, AppLocalizations l10n) {
  switch (role) {
    case 'admin':
      return l10n.admin;
    case 'user':
      return l10n.userRole;
    default:
      return _capitalize(role);
  }
}

String _statusLabel(String status, AppLocalizations l10n) {
  switch (status) {
    case 'active':
      return l10n.active;
    case 'suspended':
      return l10n.suspended;
    case 'pending':
      return l10n.pending;
    case 'deleted':
      return l10n.statusDeleted;
    default:
      return _capitalize(status);
  }
}

ImageProvider? _avatarImage(String? url) {
  final value = url?.trim() ?? '';
  if (value.isEmpty) return null;
  if (value.startsWith('data:')) {
    final comma = value.indexOf(',');
    if (comma == -1) return null;
    try {
      return MemoryImage(base64Decode(value.substring(comma + 1)));
    } catch (_) {
      return null;
    }
  }
  if (value.startsWith('http://') || value.startsWith('https://')) {
    return NetworkImage(value);
  }
  return null;
}

String _imageMimeType(XFile file) {
  final mime = file.mimeType;
  if (mime != null && mime.startsWith('image/')) return mime;
  final name = file.name.toLowerCase();
  if (name.endsWith('.png')) return 'image/png';
  if (name.endsWith('.webp')) return 'image/webp';
  if (name.endsWith('.gif')) return 'image/gif';
  return 'image/jpeg';
}

String _capitalize(String value) {
  final text = value.trim();
  if (text.isEmpty) return value;
  return '${text[0].toUpperCase()}${text.substring(1)}';
}

