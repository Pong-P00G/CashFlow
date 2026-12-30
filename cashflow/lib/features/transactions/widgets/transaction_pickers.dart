import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/transaction_suggestions.dart';
import '../../../models/account.dart';
import '../../../models/category.dart';
import '../../../models/enums.dart';
import '../../../providers/finance_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../widgets/category_badge.dart';
import '../../accounts/account_dialogs.dart';
import '../../categories/category_dialogs.dart';

/// Opens the account picker. Returns the chosen or newly created account.
Future<Account?> showAccountPickerSheet(
  BuildContext context, {
  int? selectedAccountId,
  Set<int> excludedAccountIds = const <int>{},
  String title = 'Choose account',
}) {
  return showModalBottomSheet<Account>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => _AccountPickerSheet(
      selectedAccountId: selectedAccountId,
      excludedAccountIds: excludedAccountIds,
      title: title,
    ),
  );
}

class _AccountPickerSheet extends ConsumerWidget {
  const _AccountPickerSheet({
    required this.selectedAccountId,
    required this.excludedAccountIds,
    required this.title,
  });

  final int? selectedAccountId;
  final Set<int> excludedAccountIds;
  final String title;

  Future<void> _createAccount(BuildContext context, WidgetRef ref) async {
    final currency = ref.read(settingsControllerProvider).currencyCode;
    final created = await showAccountFormDialog(
      context,
      currencyCode: currency,
    );
    if (created != null && context.mounted) {
      Navigator.of(context).pop(created);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final media = MediaQuery.of(context);
    final accounts =
        (ref.watch(accountsControllerProvider).value ?? const <Account>[])
            .where(
              (item) =>
                  !item.isArchived &&
                  !excludedAccountIds.contains(item.accountId),
            )
            .toList();
    final balances = ref.watch(accountBalancesProvider);

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.76),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            if (accounts.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  children: [
                    CategoryBadge(
                      iconData: Icons.account_balance_wallet_outlined,
                      colorHex: scheme.primary.toARGB32().toRadixString(16),
                      size: 38,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No accounts available',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Create an account to record this transaction.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  itemCount: accounts.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 4),
                  itemBuilder: (context, index) {
                    final account = accounts[index];
                    final selected = account.accountId == selectedAccountId;
                    final balance =
                        balances[account.accountId] ?? account.openingBalance;
                    return _PickerRow(
                      key: ValueKey('account-option-${account.accountId}'),
                      selected: selected,
                      onTap: () => Navigator.of(context).pop(account),
                      leading: CategoryBadge(
                        iconData: account.accountType.icon,
                        colorHex: account.color,
                        size: 36,
                      ),
                      title: account.accountName,
                      subtitle:
                          '${account.accountType.label} · ${account.currencyCode}',
                      trailing: Text(
                        Formatters.money(
                          balance,
                          currency: account.currencyCode,
                        ),
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    );
                  },
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: OutlinedButton.icon(
                onPressed: () => _createAccount(context, ref),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('New account'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the category picker. Returns the chosen or newly created category.
Future<Category?> showCategoryPickerSheet(
  BuildContext context, {
  required TransactionType transactionType,
  int? selectedCategoryId,
}) {
  return showModalBottomSheet<Category>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => _CategoryPickerSheet(
      transactionType: transactionType,
      selectedCategoryId: selectedCategoryId,
    ),
  );
}

class _CategoryPickerSheet extends ConsumerStatefulWidget {
  const _CategoryPickerSheet({
    required this.transactionType,
    required this.selectedCategoryId,
  });

  final TransactionType transactionType;
  final int? selectedCategoryId;

  @override
  ConsumerState<_CategoryPickerSheet> createState() =>
      _CategoryPickerSheetState();
}

class _CategoryPickerSheetState extends ConsumerState<_CategoryPickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _createCategory() async {
    final created = await showCategoryFormDialog(
      context,
      initialType: TransactionSuggestions.categoryTypeFor(
        widget.transactionType,
      ),
    );
    if (created != null && mounted) {
      Navigator.of(context).pop(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final media = MediaQuery.of(context);
    final allCategories =
        ref.watch(categoriesControllerProvider).value ?? const <Category>[];
    final transactions = ref.watch(sortedTransactionsProvider);
    final ranked = TransactionSuggestions.rankedCategories(
      categories: allCategories,
      transactions: transactions,
      type: widget.transactionType,
    );
    final needle = _query.trim().toLowerCase();
    final categories = needle.isEmpty
        ? ranked
        : ranked
              .where((item) => item.categoryName.toLowerCase().contains(needle))
              .toList();

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.82),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 4),
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Choose category',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search categories',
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
              if (categories.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  child: Column(
                    children: [
                      Text(
                        ranked.isEmpty
                            ? 'No categories yet'
                            : 'No matching categories',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ranked.isEmpty
                            ? 'Create one to start organizing this transaction.'
                            : 'Try a different search or create a new category.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      return _PickerRow(
                        key: ValueKey('category-option-${category.categoryId}'),
                        selected:
                            category.categoryId == widget.selectedCategoryId,
                        onTap: () => Navigator.of(context).pop(category),
                        leading: CategoryBadge(
                          icon: category.icon,
                          colorHex: category.color,
                          size: 36,
                        ),
                        title: category.categoryName,
                      );
                    },
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  16 + media.padding.bottom,
                ),
                child: OutlinedButton.icon(
                  onPressed: _createCategory,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('New category'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    super.key,
    required this.selected,
    required this.onTap,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: selected
          ? scheme.primary.withValues(alpha: 0.07)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 1),
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
              if (selected) ...[
                const SizedBox(width: 8),
                Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: scheme.accent,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
