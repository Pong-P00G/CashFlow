import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/icon_utils.dart';
import '../../models/category.dart';
import '../../models/enums.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';

/// Opens a dialog to create or edit a category. Returns the saved category.
Future<Category?> showCategoryFormDialog(
  BuildContext context, {
  Category? existing,
  CategoryType initialType = CategoryType.expense,
}) {
  return showDialog<Category?>(
    context: context,
    builder: (_) => CategoryFormDialog(
      existing: existing,
      initialType: initialType,
    ),
  );
}

class CategoryFormDialog extends ConsumerStatefulWidget {
  const CategoryFormDialog({
    super.key,
    this.existing,
    this.initialType = CategoryType.expense,
  });

  final Category? existing;
  final CategoryType initialType;

  @override
  ConsumerState<CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends ConsumerState<CategoryFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late CategoryType _type;
  late String _icon;
  late String _color;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.categoryName ?? '');
    _type = existing?.categoryType ?? widget.initialType;
    _icon = existing?.icon ?? 'other';
    _color = existing?.color ?? AppColors.swatches.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final controller = ref.read(categoriesControllerProvider.notifier);
      final Category saved;
      if (widget.existing == null) {
        saved = await controller.create(
          name: _nameController.text,
          type: _type,
          icon: _icon,
          color: _color,
        );
      } else {
        saved = await controller.updateCategory(
          widget.existing!.categoryId,
          name: _nameController.text,
          type: _type,
          icon: _icon,
          color: _color,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(saved);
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
        _error = 'Could not save the category. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final icons = IconUtils.categoryIcons.keys.toList();
    final rawSelectedColor = AppColors.fromHex(_color);
    final selectedColor = scheme.brightness == Brightness.dark
        ? AppColors.forDarkSurface(rawSelectedColor)
        : rawSelectedColor;

    return AlertDialog(
      title: Text(widget.existing == null ? 'New category' : 'Edit category'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _nameController,
                label: 'Category name',
                hint: 'Groceries',
                textInputAction: TextInputAction.done,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a category name.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Type',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              SegmentedButton<CategoryType>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: CategoryType.expense,
                    label: Text('Expense'),
                  ),
                  ButtonSegment(
                    value: CategoryType.income,
                    label: Text('Income'),
                  ),
                  ButtonSegment(
                    value: CategoryType.transfer,
                    label: Text('Transfer'),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (selection) {
                  setState(() => _type = selection.first);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Icon',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final key in icons)
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _icon = key),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: key == _icon
                              ? selectedColor.withValues(alpha: 0.18)
                              : scheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: key == _icon
                                ? selectedColor
                                : scheme.outlineVariant,
                            width: key == _icon ? 1.6 : 1,
                          ),
                        ),
                        child: Icon(
                          IconUtils.category(key),
                          size: 20,
                          color: key == _icon
                              ? selectedColor
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Color',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final swatch in AppColors.swatches)
                    InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => setState(() => _color = swatch),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.fromHex(swatch),
                          shape: BoxShape.circle,
                          border: swatch == _color
                              ? Border.all(color: scheme.onSurface, width: 2.5)
                              : null,
                        ),
                        child: swatch == _color
                            ? Icon(
                                Icons.check_rounded,
                                size: 17,
                                color: AppColors.onSwatch(
                                  AppColors.fromHex(swatch),
                                ),
                              )
                            : null,
                      ),
                    ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.error,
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
            onPressed: _save,
          ),
        ),
      ],
    );
  }
}
