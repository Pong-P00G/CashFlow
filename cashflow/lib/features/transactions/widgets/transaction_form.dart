import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/account.dart';
import '../../../models/category.dart';
import '../../../models/enums.dart';
import '../../../models/transaction.dart';
import '../../../providers/finance_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_snackbar.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/primary_button.dart';
import '../../accounts/account_dialogs.dart';
import '../../categories/category_dialogs.dart';

/// Form used for both adding and editing a transaction.
///
/// Used inside a full screen and inside the quick-add bottom sheet.
class TransactionForm extends ConsumerStatefulWidget {
  const TransactionForm({
    super.key,
    this.existing,
    this.initialType,
    this.onSaved,
    this.compact = false,
  });

  final TransactionModel? existing;

  /// Pre-selected type for a new transaction (for example from Home's
  /// "Add income" shortcut).
  final TransactionType? initialType;
  final VoidCallback? onSaved;
  final bool compact;

  @override
  ConsumerState<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends ConsumerState<TransactionForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _merchantController;
  late final TextEditingController _noteController;

  late TransactionType _type;
  int? _accountId;
  int? _categoryId;
  int? _destinationId;
  late PaymentMethod _paymentMethod;
  late DateTime _date;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _type =
        existing?.type ?? widget.initialType ?? TransactionType.expense;
    _accountId = existing?.accountId;
    _categoryId = existing?.categoryId;
    _destinationId = existing?.destinationAccountId;
    _paymentMethod = existing?.paymentMethod ?? PaymentMethod.cash;
    _date = existing?.transactionDate ?? DateTime.now();
    _amountController = TextEditingController(
      text: existing == null ? '' : _editableAmount(existing.amount),
    );
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    _merchantController = TextEditingController(
      text: existing?.merchantName ?? '',
    );
    _noteController = TextEditingController(text: existing?.note ?? '');
  }

  static String _editableAmount(double value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toString();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _merchantController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  static CategoryType _categoryTypeFor(TransactionType type) {
    switch (type) {
      case TransactionType.income:
        return CategoryType.income;
      case TransactionType.expense:
        return CategoryType.expense;
      case TransactionType.transfer:
        return CategoryType.transfer;
    }
  }

  static Account? _findAccount(List<Account> accounts, int? id) {
    if (id == null) return null;
    for (final account in accounts) {
      if (account.accountId == id) return account;
    }
    return null;
  }

  void _onTypeChanged(TransactionType next) {
    setState(() {
      _type = next;
      _error = null;
      if (next != TransactionType.transfer) _destinationId = null;
      final categories =
          ref.read(categoriesControllerProvider).value ?? const <Category>[];
      if (_categoryId != null) {
        final matches = categories.any(
          (item) =>
              item.categoryId == _categoryId &&
              item.categoryType.value == next.value,
        );
        if (!matches) _categoryId = null;
      }
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(DateTime(now.year + 5, 12, 31)) ? now : _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _date.hour,
        _date.minute,
      );
    });
  }

  Future<void> _addAccount() async {
    final currency = ref.read(settingsControllerProvider).currencyCode;
    final created = await showAccountFormDialog(
      context,
      currencyCode: currency,
    );
    if (created != null && mounted) {
      setState(() => _accountId = created.accountId);
    }
  }

  Future<void> _addCategory() async {
    final created = await showCategoryFormDialog(
      context,
      initialType: _categoryTypeFor(_type),
    );
    if (created != null && mounted) {
      setState(() => _categoryId = created.categoryId);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final amount = double.tryParse(
      _amountController.text.trim().replaceAll(',', ''),
    );
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Enter an amount greater than zero.');
      return;
    }
    final accountId = _accountId;
    final categoryId = _categoryId;
    if (accountId == null || categoryId == null) return;

    if (_type == TransactionType.transfer) {
      if (_destinationId == null || _destinationId == accountId) {
        setState(() {
          _error = 'Choose a destination account that is different.';
        });
        return;
      }
    }

    final accounts =
        ref.read(accountsControllerProvider).value ?? const <Account>[];
    final account = _findAccount(accounts, accountId);
    final input = TransactionInput(
      accountId: accountId,
      categoryId: categoryId,
      destinationAccountId: _type == TransactionType.transfer
          ? _destinationId
          : null,
      type: _type,
      amount: amount,
      currencyCode:
          account?.currencyCode ??
          ref.read(settingsControllerProvider).currencyCode,
      paymentMethod: _paymentMethod,
      transactionDate: _date,
      description: _descriptionController.text,
      merchantName: _merchantController.text,
      status: widget.existing?.status ?? TransactionStatus.posted,
      note: _noteController.text,
      locationName: widget.existing?.locationName,
    );

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final controller = ref.read(transactionsControllerProvider.notifier);
      if (widget.existing == null) {
        await controller.create(input);
      } else {
        await controller.updateTransaction(widget.existing!.id, input);
      }
      if (!mounted) return;
      showAppSnackBar(
        context,
        widget.existing == null ? 'Transaction added' : 'Transaction updated',
      );
      widget.onSaved?.call();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save the transaction. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accounts =
        (ref.watch(accountsControllerProvider).value ?? const <Account>[])
            .where((item) => !item.isArchived)
            .toList();
    final allCategories =
        ref.watch(categoriesControllerProvider).value ?? const <Category>[];
    final categories = allCategories
        .where(
          (item) => !item.isArchived && item.categoryType.value == _type.value,
        )
        .toList();
    final settings = ref.watch(settingsControllerProvider);

    final effectiveAccountId = accounts.any((a) => a.accountId == _accountId)
        ? _accountId
        : null;
    final effectiveDestinationId =
        accounts.any(
          (a) =>
              a.accountId == _destinationId &&
              a.accountId != effectiveAccountId,
        )
        ? _destinationId
        : null;
    final effectiveCategoryId =
        categories.any((c) => c.categoryId == _categoryId) ? _categoryId : null;

    final isTransfer = _type == TransactionType.transfer;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TypeSelector(
            selected: _type,
            enabled: !_saving,
            onChanged: _onTypeChanged,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: _amountController,
            label: 'Amount (${settings.currencyCode})',
            hint: '0.00',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            textInputAction: TextInputAction.next,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'Enter an amount.';
              final parsed = double.tryParse(text);
              if (parsed == null || parsed <= 0) {
                return 'Enter an amount greater than zero.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          _label(context, 'Account'),
          DropdownButtonFormField<int>(
            key: ValueKey('account-$effectiveAccountId-${accounts.length}'),
            initialValue: effectiveAccountId,
            isExpanded: true,
            decoration: const InputDecoration(
              hintText: 'Select account',
              prefixIcon: Icon(Icons.account_balance_wallet_outlined, size: 20),
            ),
            items: [
              for (final account in accounts)
                DropdownMenuItem(
                  value: account.accountId,
                  child: Text(
                    '${account.accountName} · ${account.currencyCode}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) {
              setState(() {
                _accountId = value;
                if (_destinationId == value) _destinationId = null;
              });
            },
            validator: (value) => value == null ? 'Choose an account.' : null,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _saving ? null : _addAccount,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New account'),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          _label(context, isTransfer ? 'Transfer category' : 'Category'),
          DropdownButtonFormField<int>(
            key: ValueKey(
              'category-$effectiveCategoryId-${categories.length}-${_type.value}',
            ),
            initialValue: effectiveCategoryId,
            isExpanded: true,
            decoration: InputDecoration(
              hintText: categories.isEmpty
                  ? 'No ${_type.label.toLowerCase()} categories yet'
                  : 'Select category',
              prefixIcon: const Icon(Icons.category_outlined, size: 20),
            ),
            items: [
              for (final category in categories)
                DropdownMenuItem(
                  value: category.categoryId,
                  child: Text(
                    category.categoryName,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) => setState(() => _categoryId = value),
            validator: (value) => value == null ? 'Choose a category.' : null,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _saving ? null : _addCategory,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New category'),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (isTransfer) ...[
            _label(context, 'To account'),
            DropdownButtonFormField<int>(
              key: ValueKey(
                'destination-$effectiveDestinationId-${accounts.length}-$effectiveAccountId',
              ),
              initialValue: effectiveDestinationId,
              isExpanded: true,
              decoration: const InputDecoration(
                hintText: 'Select destination account',
                prefixIcon: Icon(Icons.arrow_forward_rounded, size: 20),
              ),
              items: [
                for (final account in accounts)
                  if (account.accountId != effectiveAccountId)
                    DropdownMenuItem(
                      value: account.accountId,
                      child: Text(
                        '${account.accountName} · ${account.currencyCode}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
              ],
              onChanged: (value) => setState(() => _destinationId = value),
              validator: (value) =>
                  value == null ? 'Choose a destination account.' : null,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          _label(context, 'Payment method'),
          DropdownButtonFormField<PaymentMethod>(
            key: ValueKey('payment-$_paymentMethod'),
            initialValue: _paymentMethod,
            isExpanded: true,
            decoration: InputDecoration(
              prefixIcon: Icon(_paymentMethod.icon, size: 20),
            ),
            items: [
              for (final method in PaymentMethod.values)
                DropdownMenuItem(
                  value: method,
                  child: Text(method.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _paymentMethod = value);
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          _label(context, 'Date'),
          InkWell(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            onTap: _saving ? null : _pickDate,
            child: InputDecorator(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.calendar_today_outlined, size: 20),
              ),
              child: Text(
                Formatters.date(_date),
                style: theme.textTheme.bodyLarge,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: _descriptionController,
            label: 'Description (optional)',
            hint: 'Lunch with friends',
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: _merchantController,
            label: 'Merchant (optional)',
            hint: 'Store or payee',
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: _noteController,
            label: 'Note (optional)',
            hint: 'Add details',
            maxLines: 2,
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppCard(
              color: scheme.error.withValues(alpha: 0.08),
              borderSide: BorderSide(
                color: scheme.error.withValues(alpha: 0.3),
              ),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 20,
                    color: scheme.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _error!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xxl),
          PrimaryButton(
            label: widget.existing == null
                ? 'Save transaction'
                : 'Save changes',
            loading: _saving,
            onPressed: _submit,
          ),
          if (widget.compact) const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }

  Widget _label(BuildContext context, String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Compact three-way selector that keeps each label on one line on narrow
/// phones, unlike the default [SegmentedButton] which wraps words mid-letter.
class _TypeSelector extends StatelessWidget {
  const _TypeSelector({
    required this.selected,
    required this.enabled,
    required this.onChanged,
  });

  final TransactionType selected;
  final bool enabled;
  final ValueChanged<TransactionType> onChanged;

  static const _options = <(TransactionType, IconData, String)>[
    (TransactionType.expense, Icons.north_east_rounded, 'Expense'),
    (TransactionType.income, Icons.south_west_rounded, 'Income'),
    (TransactionType.transfer, Icons.swap_horiz_rounded, 'Transfer'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          for (final (type, icon, label) in _options)
            Expanded(
              child: Semantics(
                button: true,
                selected: selected == type,
                label: label,
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: enabled ? () => onChanged(type) : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      decoration: BoxDecoration(
                        color: selected == type
                            ? scheme.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            icon,
                            size: 16,
                            color: selected == type
                                ? scheme.onPrimary
                                : scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                maxLines: 1,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: selected == type
                                      ? scheme.onPrimary
                                      : scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
