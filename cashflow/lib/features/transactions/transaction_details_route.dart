import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/transaction.dart';
import '../../providers/finance_providers.dart';
import 'transaction_details_screen.dart';

/// Loads a transaction by id for the details screen.
class TransactionDetailsRoute extends ConsumerWidget {
  const TransactionDetailsRoute({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(transactionsControllerProvider);
    final list = state.value;

    TransactionModel? find(List<TransactionModel>? items) {
      if (items == null) return null;
      for (final item in items) {
        if (item.id == id) return item;
      }
      return null;
    }

    final transaction = find(list);

    if (transaction == null && state.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (transaction == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Transaction details')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Transaction not found'),
              const SizedBox(height: 12),
              Builder(
                builder: (context) => TextButton(
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/transactions');
                    }
                  },
                  child: const Text('Back to transactions'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return TransactionDetailsScreen(transaction: transaction);
  }
}