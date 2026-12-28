import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../models/enums.dart';
import '../../models/transaction.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/app_bar_action.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../core/icons/app_icons.dart';
import '../../widgets/transaction_tile.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  TransactionType? _filter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final transactionsState = ref.watch(transactionsControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: [
          AppBarAction(
            icon: Icons.add_rounded,
            tooltip: 'Add transaction',
            onPressed: () => context.push('/transactions/add'),
          ),
        ],
      ),
      body: AsyncValueView<List<TransactionModel>>(
        value: transactionsState,
        onRetry: () =>
            ref.read(transactionsControllerProvider.notifier).refresh(),
        builder: (transactions) {
          final categories = ref.watch(categoriesByIdProvider);
          final sorted = [...transactions]
            ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
          final filtered = sorted.where((transaction) {
            if (_filter != null && transaction.type != _filter) return false;
            if (_query.isEmpty) return true;
            final query = _query.toLowerCase();
            final category =
                categories[transaction.categoryId]?.categoryName
                    .toLowerCase() ??
                '';
            return transaction.title.toLowerCase().contains(query) ||
                category.contains(query) ||
                (transaction.note?.toLowerCase().contains(query) ?? false) ||
                (transaction.merchantName?.toLowerCase().contains(query) ??
                    false);
          }).toList();

          final rows = <Object>[];
          String? lastLabel;
          for (final transaction in filtered) {
            final label = Formatters.dayLabel(transaction.transactionDate);
            if (label != lastLabel) {
              rows.add(label);
              lastLabel = label;
            }
            rows.add(transaction);
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value.trim()),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search transactions',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _FilterChip(
                      label: 'All',
                      selected: _filter == null,
                      onTap: () => setState(() => _filter = null),
                    ),
                    _FilterChip(
                      label: 'Income',
                      selected: _filter == TransactionType.income,
                      onTap: () =>
                          setState(() => _filter = TransactionType.income),
                    ),
                    _FilterChip(
                      label: 'Expense',
                      selected: _filter == TransactionType.expense,
                      onTap: () =>
                          setState(() => _filter = TransactionType.expense),
                    ),
                    _FilterChip(
                      label: 'Transfer',
                      selected: _filter == TransactionType.transfer,
                      onTap: () =>
                          setState(() => _filter = TransactionType.transfer),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: filtered.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(
                          16,
                          40,
                          16,
                          100 + MediaQuery.paddingOf(context).bottom,
                        ),
                        children: [
                          EmptyState(
                            icon: AppIcons.transactions(
                              size: 34,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            title: transactions.isEmpty
                                ? 'No transactions yet'
                                : 'No matching transactions',
                            message: transactions.isEmpty
                                ? 'Add your first income or expense to '
                                      'get started.'
                                : 'Try a different search or filter.',
                            actionLabel: transactions.isEmpty
                                ? 'Add transaction'
                                : null,
                            onAction: transactions.isEmpty
                                ? () => context.push('/transactions/add')
                                : null,
                          ),
                        ],
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(
                          16,
                          4,
                          16,
                          110 + MediaQuery.paddingOf(context).bottom,
                        ),
                        itemCount: rows.length,
                        itemBuilder: (context, index) {
                          final row = rows[index];
                          if (row is String) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8, bottom: 6),
                              child: Text(
                                row,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            );
                          }
                          final transaction = row as TransactionModel;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: TransactionTile(
                              transaction: transaction,
                              showDate: false,
                              onTap: () => context.push(
                                '/transactions/${transaction.id}',
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
