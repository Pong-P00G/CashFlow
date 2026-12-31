import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/enums.dart';
import '../../providers/auth_providers.dart';
import '../../providers/workspace_providers.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/sign_out_dialog.dart';
import '../transactions/add_transaction_sheet.dart';
import 'app_drawer.dart';
import 'bottom_nav_bar.dart';

/// App shell: Home, Activity, +, Net worth, Insights and the Apps drawer.
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _select(int branchIndex) {
    HapticFeedback.selectionClick();
    navigationShell.goBranch(
      branchIndex,
      initialLocation: branchIndex == navigationShell.currentIndex,
    );
  }

  void _add(BuildContext context, {TransactionType? type}) {
    HapticFeedback.mediumImpact();
    showAddTransactionSheet(context, type: type);
  }

  Future<void> _openDrawer(BuildContext context, WidgetRef ref) async {
    final result = await showAppDrawer(
      context,
      currentBranch: navigationShell.currentIndex,
    );
    if (!context.mounted || result == null) return;
    switch (result) {
      case AppDrawerBranch(:final index):
        _select(index);
      case AppDrawerRoute(:final path):
        context.push(path);
      case AppDrawerQuickAdd(:final type):
        _add(context, type: type);
      case AppDrawerSignOut():
        await _signOut(context, ref);
    }
  }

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
    // Loads data from all API list endpoints once the user is signed in.
    ref.watch(workspaceControllerProvider);
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: FloatingBottomBar(
        currentIndex: navigationShell.currentIndex,
        onSelected: _select,
        onAdd: () => _add(context),
        onOpenApps: () => _openDrawer(context, ref),
      ),
    );
  }
}
