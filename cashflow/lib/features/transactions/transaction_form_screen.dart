import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/icons/app_icons.dart';
import '../../models/enums.dart';
import '../../models/transaction.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import 'widgets/transaction_form.dart';

void _leaveRoute(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/transactions');
  }
}

/// Add transaction screen (`transactionId == null`) or edit screen.
class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({
    super.key,
    this.transactionId,
    this.initialType,
    this.initialAccountId,
    this.initialCategoryId,
    this.initialDate,
  });

  final int? transactionId;
  final TransactionType? initialType;
  final int? initialAccountId;
  final int? initialCategoryId;
  final DateTime? initialDate;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  bool _dirty = false;
  bool _allowClose = false;
  bool _confirming = false;

  Future<void> _confirmDiscard() async {
    if (_confirming) return;
    _confirming = true;
    final discard = await showConfirmDialog(
      context,
      title: 'Discard this transaction?',
      message: 'Your changes will not be saved.',
      confirmLabel: 'Discard',
      cancelLabel: 'Keep editing',
      destructive: true,
    );
    _confirming = false;
    if (!discard || !mounted) return;
    setState(() => _allowClose = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _leaveRoute(context);
    });
  }

  void _onSaved() {
    setState(() {
      _allowClose = true;
      _dirty = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _leaveRoute(context);
    });
  }

  void _onDirtyChanged(bool value) {
    if (!mounted) return;
    setState(() => _dirty = value);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _allowClose || !_dirty,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || _allowClose) return;
        _confirmDiscard();
      },
      child: widget.transactionId == null
          ? Scaffold(
              appBar: AppBar(title: const Text('Add transaction')),
              body: SafeArea(
                top: false,
                child: TransactionForm(
                  initialType: widget.initialType,
                  initialAccountId: widget.initialAccountId,
                  initialCategoryId: widget.initialCategoryId,
                  initialDate: widget.initialDate,
                  onSaved: _onSaved,
                  onDirtyChanged: _onDirtyChanged,
                ),
              ),
            )
          : _EditTransactionLoader(
              transactionId: widget.transactionId!,
              onSaved: _onSaved,
              onDirtyChanged: _onDirtyChanged,
            ),
    );
  }
}

class _EditTransactionLoader extends ConsumerWidget {
  const _EditTransactionLoader({
    required this.transactionId,
    required this.onSaved,
    required this.onDirtyChanged,
  });

  final int transactionId;
  final VoidCallback onSaved;
  final ValueChanged<bool> onDirtyChanged;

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
            size: 24,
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
      body: SafeArea(
        top: false,
        child: TransactionForm(
          key: ValueKey('edit-${transaction.id}'),
          existing: transaction,
          onSaved: onSaved,
          onDirtyChanged: onDirtyChanged,
        ),
      ),
    );
  }
}
