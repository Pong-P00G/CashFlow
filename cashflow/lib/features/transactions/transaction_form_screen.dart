import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/enums.dart';
import '../../models/transaction.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/empty_state.dart';
import '../../core/icons/app_icons.dart';
import 'widgets/transaction_form.dart';

/// Add transaction screen (`transactionId == null`) or edit screen.
class TransactionFormScreen extends StatelessWidget {
  const TransactionFormScreen({
    super.key,
    this.transactionId,
    this.initialType,
  });

  final int? transactionId;
  final TransactionType? initialType;

  void _leave(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/transactions');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (transactionId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Add transaction')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: TransactionForm(
            initialType: initialType,
            onSaved: () => _leave(context),
          ),
        ),
      );
    }
    return _EditTransactionLoader(
      transactionId: transactionId!,
      onSaved: () => _leave(context),
    );
  }
}

class _EditTransactionLoader extends ConsumerWidget {
  const _EditTransactionLoader({
    required this.transactionId,
    required this.onSaved,
  });

  final int transactionId;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(transactionsControllerProvider);
    final list = state.value;

    TransactionModel? find(List<TransactionModel>? items) {
      if (items == null) return null;
      for (final item in items) {
        if (item.id == transactionId) return item;
      }
      return null;
    }

    final transaction = find(list);

    if (transaction == null && state.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit transaction')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (transaction == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit transaction')),
        body: EmptyState(
          icon: AppIcons.transactions(
            size: 34,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: 'Transaction not found',
          message: 'It may have been deleted.',
          actionLabel: 'Back to transactions',
          onAction: () => context.go('/transactions'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Edit transaction')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: TransactionForm(
          key: ValueKey('edit-${transaction.id}'),
          existing: transaction,
          onSaved: onSaved,
        ),
      ),
    );
  }
}
