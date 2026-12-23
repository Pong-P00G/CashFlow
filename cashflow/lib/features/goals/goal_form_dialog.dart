import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../models/savings_goal.dart';
import '../../models/account.dart';
import '../../providers/finance_providers.dart';
import '../../providers/settings_providers.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';

/// Opens a dialog to create a savings goal. Returns the saved goal.
Future<SavingsGoal?> showGoalFormDialog(
  BuildContext context, {
  SavingsGoal? existing,
}) {
  return showDialog<SavingsGoal?>(
    context: context,
    builder: (_) => GoalFormDialog(existing: existing),
  );
}

class GoalFormDialog extends ConsumerStatefulWidget {
  const GoalFormDialog({super.key, this.existing});

  final SavingsGoal? existing;

  @override
  ConsumerState<GoalFormDialog> createState() => _GoalFormDialogState();
}

class _GoalFormDialogState extends ConsumerState<GoalFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _targetController = TextEditingController();
  final _currentController = TextEditingController();

  DateTime _targetDate = DateTime.now().add(const Duration(days: 30));
  int? _linkedAccountId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController.text = existing?.goalName ?? '';
    _targetController.text = existing?.targetAmount.toString() ?? '';
    _currentController.text = existing?.currentAmount.toString() ?? '';
    _targetDate = existing?.targetDate ?? DateTime.now().add(const Duration(days: 30));
    _linkedAccountId = existing?.linkedAccountId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    _currentController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked == null || !mounted) return;
    setState(() => _targetDate = picked);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final target = double.tryParse(
      _targetController.text.trim().replaceAll(',', ''),
    );
    final current = double.tryParse(
      _currentController.text.trim().replaceAll(',', ''),
    ) ?? 0;
    if (target == null || target <= 0) {
      setState(() => _error = 'Enter a target greater than zero.');
      return;
    }

    final currency = ref.read(settingsControllerProvider).currencyCode;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final controller = ref.read(goalsControllerProvider.notifier);
      await controller.create(
        SavingsGoalInput(
          goalName: _nameController.text,
          targetAmount: target,
          currentAmount: current,
          currencyCode: currency,
          targetDate: _targetDate,
          linkedAccountId: _linkedAccountId,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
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
        _error = 'Could not save the goal. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accounts = ref.watch(accountsControllerProvider).value ?? const <Account>[];

    return AlertDialog(
      title: const Text('New goal'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _nameController,
                label: 'Goal name',
                hint: 'Vacation fund',
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a goal name.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _targetController,
                label: 'Target amount',
                hint: '0.00',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return 'Enter a target.';
                  if (double.tryParse(text.replaceAll(',', '')) == null) {
                    return 'Enter a valid number.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _currentController,
                label: 'Saved so far',
                hint: '0.00',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return null;
                  if (double.tryParse(text.replaceAll(',', '')) == null) {
                    return 'Enter a valid number.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Target date',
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
                    Formatters.date(_targetDate),
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Linked account (optional)',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<int?>(
                initialValue: _linkedAccountId,
                isExpanded: true,
                decoration: const InputDecoration(
                  hintText: 'Select account',
                  prefixIcon: Icon(Icons.account_balance_wallet_outlined, size: 20),
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('None'),
                  ),
                  for (final account in accounts)
                    DropdownMenuItem<int?>(
                      value: account.accountId,
                      child: Text(account.accountName),
                    ),
                ],
                onChanged: (value) => setState(() => _linkedAccountId = value),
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
            label: 'Create',
            loading: _saving,
            onPressed: _submit,
          ),
        ),
      ],
    );
  }
}