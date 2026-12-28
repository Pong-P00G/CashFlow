import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/account.dart';
import '../../providers/finance_providers.dart';
import 'account_details_screen.dart';

/// Loads an account by id for the details screen.
class AccountDetailsRoute extends ConsumerWidget {
  const AccountDetailsRoute({super.key, required this.accountId});

  final int accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(accountsControllerProvider);
    final accounts = state.value;

    Account? find(List<Account>? items) {
      if (items == null) return null;
      for (final item in items) {
        if (item.accountId == accountId) return item;
      }
      return null;
    }

    final account = find(accounts);

    if (account == null && state.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (account == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Account details')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Account not found'),
              const SizedBox(height: 12),
              Builder(
                builder: (context) => TextButton(
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/accounts');
                    }
                  },
                  child: const Text('Back to accounts'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return AccountDetailsScreen(account: account);
  }
}
