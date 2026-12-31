import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/icons/app_icons.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../models/enums.dart';
import '../../models/transaction.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/app_bar_action.dart';
import '../../widgets/app_card.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/transaction_tile.dart';
import 'add_transaction_sheet.dart';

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
            iconWidget: AppIcons.add(size: 21),
            tooltip: 'Add transaction',
            onPressed: () => showAddTransactionSheet(context),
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

          // Group rows by day so each date becomes a heading above a single
          // rounded white card, filling the gaps left by the flat row tile.
          final sections = <_DaySection>[];
          for (final transaction in filtered) {
            final label = Formatters.dayLabel(transaction.transactionDate);
            if (sections.isEmpty || sections.last.label != label) {
              sections.add(_DaySection(label, [transaction]));
            } else {
              sections.last.transactions.add(transaction);
            }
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
              const SizedBox(height: 6),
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
                              size: 24,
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
                                ? () => showAddTransactionSheet(context)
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
                        itemCount: sections.length,
                        itemBuilder: (context, index) {
                          final section = sections[index];
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        section.label,
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                    Text(
                                      '${section.transactions.length}',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              AppCard(
                                borderRadius: BorderRadius.circular(22),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Column(
                                  children: [
                                    for (
                                      var i = 0;
                                      i < section.transactions.length;
                                      i++
                                    ) ...[
                                      TransactionTile(
                                        transaction: section.transactions[i],
                                        showDate: false,
                                        onTap: () => context.push(
                                          '/transactions/'
                                          '${section.transactions[i].id}',
                                        ),
                                      ),
                                      if (i != section.transactions.length - 1)
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.md,
                                          ),
                                          child: Divider(
                                            height: 1,
                                            color: scheme.outlineVariant
                                                .withValues(alpha: 0.7),
                                          ),
                                        ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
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

class _DaySection {
  _DaySection(this.label, this.transactions);

  final String label;
  final List<TransactionModel> transactions;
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
