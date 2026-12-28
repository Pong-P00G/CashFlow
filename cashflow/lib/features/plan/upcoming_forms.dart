import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../models/account.dart';
import '../../models/category.dart';
import '../../models/enums.dart';
import '../../models/upcoming.dart';
import '../../models/workspace.dart';
import '../../providers/finance_providers.dart';
import '../../providers/upcoming_providers.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/primary_button.dart';

Future<bool?> showBillFormSheet(BuildContext context, {BillRecord? bill}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => BillFormSheet(bill: bill),
  );
}

Future<bool?> showRecurringFormSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const RecurringFormSheet(),
  );
}

class BillFormSheet extends ConsumerStatefulWidget {
  const BillFormSheet({super.key, this.bill});

  final BillRecord? bill;

  @override
  ConsumerState<BillFormSheet> createState() => _BillFormSheetState();
}

class _BillFormSheetState extends ConsumerState<BillFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _amount;
  int? _accountId;
  int? _categoryId;
  BillFrequency _frequency = BillFrequency.monthly;
  DateTime _nextDueDate = DateTime.now().add(const Duration(days: 7));
  bool _autoPay = false;
  int _reminderDays = 3;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final bill = widget.bill;
    _name = TextEditingController(text: bill?.name ?? '');
    _amount = TextEditingController(
      text: bill == null ? '' : bill.expectedAmount.toStringAsFixed(2),
    );
    _accountId = bill?.accountId;
    _categoryId = bill?.categoryId;
    if (bill != null) {
      _frequency = BillFrequency.fromValue(bill.frequency);
      _nextDueDate = bill.nextDueDate;
      _autoPay = bill.autoPay;
      _reminderDays = bill.reminderDaysBefore;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _nextDueDate = picked);
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    final accounts = ref.read(accountsControllerProvider).value ?? const [];
    if (accounts.isEmpty) {
      showAppSnackBar(
        context,
        'Add an account before creating a bill.',
        isError: true,
      );
      return;
    }
    final accountId = _accountId ?? accounts.first.accountId;
    final amount = double.tryParse(
      _amount.text.trim().replaceAll(',', ''),
    );
    if (amount == null || amount <= 0) return;
    final account = accounts.firstWhere(
      (item) => item.accountId == accountId,
      orElse: () => accounts.first,
    );
    setState(() => _saving = true);
    try {
      final controller = ref.read(billsControllerProvider.notifier);
      if (widget.bill == null) {
        await controller.create(
          name: _name.text.trim(),
          expectedAmount: amount,
          currencyCode: account.currencyCode,
          accountId: accountId,
          categoryId: _categoryId,
          frequency: _frequency,
          nextDueDate: _nextDueDate,
          autoPay: _autoPay,
          reminderDaysBefore: _reminderDays,
        );
      } else {
        await controller.updateBill(widget.bill!.billId, {
          'name': _name.text.trim(),
          'expected_amount': amount,
          'account_id': accountId,
          'category_id': _categoryId,
          'frequency': _frequency.value,
          'next_due_date': _dateOnly(_nextDueDate),
          'auto_pay': _autoPay,
          'reminder_days_before': _reminderDays,
        });
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accounts =
        ref.watch(accountsControllerProvider).value ?? const <Account>[];
    final categories =
        (ref.watch(categoriesControllerProvider).value ?? const <Category>[])
            .where((item) => item.categoryType == CategoryType.expense)
            .toList();
    final hasAccounts = accounts.isNotEmpty;

    return _SheetSurface(
      title: widget.bill == null ? 'Add bill' : 'Edit bill',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _name,
              label: 'Bill name',
              hint: 'e.g. Electricity',
              textCapitalization: TextCapitalization.sentences,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Enter a name'
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _amount,
              label: 'Expected amount',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              validator: (value) {
                final parsed = double.tryParse(
                  (value ?? '').trim().replaceAll(',', ''),
                );
                return parsed == null || parsed <= 0
                    ? 'Enter an amount greater than zero'
                    : null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<int>(
              initialValue: _accountId ?? (hasAccounts ? accounts.first.accountId : null),
              decoration: const InputDecoration(labelText: 'Account'),
              items: [
                for (final account in accounts)
                  DropdownMenuItem(
                    value: account.accountId,
                    child: Text(account.accountName, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => _accountId = value),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<int?>(
              initialValue: _categoryId,
              decoration: const InputDecoration(labelText: 'Category (optional)'),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('None')),
                for (final category in categories)
                  DropdownMenuItem<int?>(
                    value: category.categoryId,
                    child: Text(
                      category.categoryName,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => _categoryId = value),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<BillFrequency>(
                    initialValue: _frequency,
                    decoration: const InputDecoration(labelText: 'Frequency'),
                    items: [
                      for (final item in BillFrequency.values)
                        DropdownMenuItem(value: item, child: Text(item.label)),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _frequency = value);
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Next due'),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              Formatters.date(_nextDueDate),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 16,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<int>(
              initialValue: _reminderDays,
              decoration: const InputDecoration(labelText: 'Remind me before'),
              items: const [
                DropdownMenuItem(value: 0, child: Text('On the due date')),
                DropdownMenuItem(value: 1, child: Text('1 day before')),
                DropdownMenuItem(value: 3, child: Text('3 days before')),
                DropdownMenuItem(value: 7, child: Text('7 days before')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _reminderDays = value);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Auto-pay'),
              subtitle: const Text('Mark this bill as paid automatically by bank'),
              value: _autoPay,
              onChanged: (value) => setState(() => _autoPay = value),
            ),
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              label: widget.bill == null ? 'Add bill' : 'Save changes',
              loading: _saving,
              onPressed: hasAccounts ? _save : null,
            ),
          ],
        ),
      ),
    );
  }
}

class RecurringFormSheet extends ConsumerStatefulWidget {
  const RecurringFormSheet({super.key});

  @override
  ConsumerState<RecurringFormSheet> createState() => _RecurringFormSheetState();
}

class _RecurringFormSheetState extends ConsumerState<RecurringFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _description = TextEditingController();
  TransactionType _type = TransactionType.expense;
  RecurringFrequency _frequency = RecurringFrequency.monthly;
  int? _accountId;
  int? _categoryId;
  DateTime _nextRunDate = DateTime.now().add(const Duration(days: 7));
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextRunDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _nextRunDate = picked);
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    final accounts = ref.read(accountsControllerProvider).value ?? const [];
    if (accounts.isEmpty) {
      showAppSnackBar(
        context,
        'Add an account before creating a recurring transaction.',
        isError: true,
      );
      return;
    }
    if (_categoryId == null) {
      showAppSnackBar(context, 'Choose a category.', isError: true);
      return;
    }
    final amount = double.tryParse(
      _amount.text.trim().replaceAll(',', ''),
    );
    if (amount == null || amount <= 0) return;
    final accountId = _accountId ?? accounts.first.accountId;
    final account = accounts.firstWhere(
      (item) => item.accountId == accountId,
      orElse: () => accounts.first,
    );
    setState(() => _saving = true);
    try {
      await ref.read(recurringControllerProvider.notifier).create(
        accountId: accountId,
        categoryId: _categoryId!,
        type: _type,
        amount: amount,
        currencyCode: account.currencyCode,
        frequency: _frequency,
        nextRunDate: _nextRunDate,
        description: _description.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accounts =
        ref.watch(accountsControllerProvider).value ?? const <Account>[];
    final categories =
        (ref.watch(categoriesControllerProvider).value ?? const <Category>[])
            .where(
              (item) =>
                  (_type == TransactionType.income &&
                      item.categoryType == CategoryType.income) ||
                  (_type == TransactionType.expense &&
                      item.categoryType == CategoryType.expense),
            )
            .toList();
    if (_categoryId != null &&
        !categories.any((item) => item.categoryId == _categoryId)) {
      _categoryId = null;
    }

    return _SheetSurface(
      title: 'Add recurring',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<TransactionType>(
              segments: const [
                ButtonSegment(
                  value: TransactionType.expense,
                  label: Text('Expense'),
                  icon: Icon(Icons.north_east_rounded),
                ),
                ButtonSegment(
                  value: TransactionType.income,
                  label: Text('Income'),
                  icon: Icon(Icons.south_west_rounded),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (selection) {
                setState(() {
                  _type = selection.first;
                  _categoryId = null;
                });
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _description,
              label: 'Description (optional)',
              hint: 'e.g. Monthly rent',
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _amount,
              label: 'Amount',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              validator: (value) {
                final parsed = double.tryParse(
                  (value ?? '').trim().replaceAll(',', ''),
                );
                return parsed == null || parsed <= 0
                    ? 'Enter an amount greater than zero'
                    : null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<int>(
              initialValue: _accountId ?? (accounts.isEmpty ? null : accounts.first.accountId),
              decoration: const InputDecoration(labelText: 'Account'),
              items: [
                for (final account in accounts)
                  DropdownMenuItem(
                    value: account.accountId,
                    child: Text(
                      account.accountName,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => _accountId = value),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<int>(
              key: ValueKey('${_type.value}-$_categoryId'),
              initialValue: _categoryId,
              decoration: const InputDecoration(labelText: 'Category'),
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
              validator: (value) =>
                  value == null ? 'Choose a category' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<RecurringFrequency>(
                    initialValue: _frequency,
                    decoration: const InputDecoration(labelText: 'Frequency'),
                    items: [
                      for (final item in RecurringFrequency.values)
                        DropdownMenuItem(value: item, child: Text(item.label)),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _frequency = value);
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Next date'),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              Formatters.date(_nextRunDate),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 16,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Add recurring',
              loading: _saving,
              onPressed: accounts.isEmpty ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetSurface extends StatelessWidget {
  const _SheetSurface({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Material(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.9,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.outline,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Local helper so form payloads match the API date format.
String _dateOnly(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}


