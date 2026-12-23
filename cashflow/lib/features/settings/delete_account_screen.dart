import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_spacing.dart';
import '../../providers/auth_providers.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/primary_button.dart';

/// Delete account confirmation screen.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _confirmController = TextEditingController();
  bool _deleting = false;

  @override
  void dispose() {
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_confirmController.text.trim() != 'DELETE') {
      showAppSnackBar(context, 'Type DELETE to confirm.', isError: true);
      return;
    }
    setState(() => _deleting = true);
    try {
      final error = await ref.read(authControllerProvider.notifier).deleteAccount();
      if (!mounted) return;
      if (error != null) {
        showAppSnackBar(context, error, isError: true);
        setState(() => _deleting = false);
      } else {
        showAppSnackBar(context, 'Account deleted');
        context.go('/login');
      }
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Could not delete account. Try again.', isError: true);
      setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Delete account')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This action is permanent and cannot be undone.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: scheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Type DELETE to confirm you want to permanently delete your account.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            TextField(
              controller: _confirmController,
              decoration: const InputDecoration(
                hintText: 'Type DELETE',
              ),
              textCapitalization: TextCapitalization.characters,
            ),
            const SizedBox(height: AppSpacing.xxl),
            PrimaryButton(
              label: 'Delete account permanently',
              loading: _deleting,
              destructive: true,
              onPressed: _delete,
            ),
          ],
        ),
      ),
    );
  }
}