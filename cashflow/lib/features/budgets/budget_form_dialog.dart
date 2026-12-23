import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../models/budget.dart';
import '../../models/category.dart';
import '../../core/utils/formatters.dart';
import '../../models/enums.dart';
import '../../providers/finance_providers.dart';
import '../../providers/settings_providers.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';

/// Dialog to create or edit a budget.
Future<Budget?> showBudgetFormDialog(
  BuildContext context, {
  Budget? existing,
}) {
  return showDialog<Budget?>(
    context: context,
    builder: (_) => BudgetFormDialog(existing: existing),
  );
}

class BudgetFormDialog extends ConsumerStatefulWidget {
  const BudgetFormDialog({super.key, this.existing});

  final Budget? existing;

  @override
  ConsumerState<BudgetFormDialog> createState() => _BudgetFormDialogState();
}

class _BudgetFormDialogState extends ConsumerState<BudgetFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();

  int? _categoryId;
  BudgetPeriodType _periodType = BudgetPeriodType.monthly;
  DateTime _startDate = DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      _nameController.text = widget.existing!.budgetName;
      _amountController.text = widget.existing!.amount.toStringAsFixed(2);
      _categoryId = widget.existing!.categoryId;
      _periodType = widget.existing!.budgetType;
      _startDate = widget.existing!.startDate;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked == null || !mounted) return;
    setState(() => _startDate = picked);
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
    final categoryId = _categoryId;
    if (categoryId == null) {
      setState(() => _error = 'Choose a category.');
      return;
    }

    final currency = ref.read(settingsControllerProvider).currencyCode;
    final startDate = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final endDate = _periodType.endFor(startDate);

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(budgetsControllerProvider.notifier).create(
            BudgetInput(
              categoryId: categoryId,
              budgetName: _nameController.text,
              budgetType: _periodType,
              amount: amount,
              currencyCode: currency,
              startDate: startDate,
              endDate: endDate,
              rolloverEnabled: false,
            ),
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      showAppSnackBar(context, 'Budget created');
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
        _error = 'Could not save the budget. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = ref.watch(categoriesControllerProvider).value ?? const <Category>[];
    final expenseCategories = categories
        .where((c) => c.categoryType == CategoryType.expense)
        .toList();

    return AlertDialog(
      title: Text(widget.existing == null ? 'Create budget' : 'Edit budget'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _nameController,
                label: 'Budget name',
                hint: 'Groceries',
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a budget name.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Category',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<int>(
                value: _categoryId,
                isExpanded: true,
                decoration: const InputDecoration(
                  hintText: 'Select expense category',
                  prefixIcon: Icon(Icons.category_outlined, size: 20),
                ),
                items: [
                  for (final category in expenseCategories)
                    DropdownMenuItem(
                      value: category.categoryId,
                      child: Text(category.categoryName),
                    ),
                ],
                onChanged: (value) => setState(() => _categoryId = value),
                validator: (value) => value == null ? 'Choose a category.' : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Period',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<BudgetPeriodType>(
                value: _periodType,
                isExpanded: true,
                items: [
                  for (final type in BudgetPeriodType.values)
                    DropdownMenuItem(
                      value: type,
                      child: Text(type.label),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _periodType = value);
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                controller: _amountController,
                label: 'Amount',
                hint: '0.00',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
              Text(
                'Start date',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.calendar_today_outlined, size: 20),
                  ),
                  child: Text(
                    Formatters.date(_startDate),
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        SizedBox(
          width: 110,
          child: PrimaryButton(
            label: widget.existing == null ? 'Create' : 'Save',
            loading: _saving,
            onPressed: _submit,
          ),
        ),
      ],
    );
  }
}