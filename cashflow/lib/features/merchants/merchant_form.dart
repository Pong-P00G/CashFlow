import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../../models/workspace.dart';
import '../../providers/merchant_providers.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';

/// Opens the add/edit merchant form as a modal bottom sheet.
Future<bool?> showMerchantFormSheet(
  BuildContext context, {
  MerchantRecord? merchant,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _MerchantFormSheet(merchant: merchant),
  );
}

class _MerchantFormSheet extends StatelessWidget {
  const _MerchantFormSheet({this.merchant});

  final MerchantRecord? merchant;

  @override
  Widget build(BuildContext context) {
    return _SheetSurface(
      title: merchant == null ? 'Add merchant' : 'Edit merchant',
      child: _MerchantForm(merchant: merchant),
    );
  }
}

class _MerchantForm extends ConsumerStatefulWidget {
  const _MerchantForm({this.merchant});

  final MerchantRecord? merchant;

  @override
  ConsumerState<_MerchantForm> createState() => _MerchantFormState();
}

class _MerchantFormState extends ConsumerState<_MerchantForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _website;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _notes;
  bool _active = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final merchant = widget.merchant;
    _name = TextEditingController(text: merchant?.name ?? '');
    _website = TextEditingController(text: merchant?.website ?? '');
    _phone = TextEditingController(text: merchant?.phone ?? '');
    _email = TextEditingController(text: merchant?.email ?? '');
    _notes = TextEditingController(text: merchant?.notes ?? '');
    _active = merchant?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _website.dispose();
    _phone.dispose();
    _email.dispose();
    _notes.dispose();
    super.dispose();
  }

  static String? _clean(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final controller = ref.read(merchantsControllerProvider.notifier);
      final name = _name.text.trim();
      final website = _clean(_website.text);
      final phone = _clean(_phone.text);
      final email = _clean(_email.text);
      final notes = _clean(_notes.text);
      final existing = widget.merchant;
      if (existing == null) {
        await controller.create(
          name: name,
          website: website,
          phone: phone,
          email: email,
          notes: notes,
          isActive: _active,
        );
      } else {
        await controller.updateMerchant(existing.merchantId, {
          'name': name,
          'website': website,
          'phone': phone,
          'email': email,
          'notes': notes,
          'is_active': _active,
        });
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not save this merchant. Try again.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            key: const ValueKey('merchant_name'),
            controller: _name,
            label: 'Name',
            hint: 'e.g. Whole Foods',
            textCapitalization: TextCapitalization.words,
            validator: (value) => (value == null || value.trim().isEmpty)
                ? 'Enter a merchant name'
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const ValueKey('merchant_website'),
            controller: _website,
            label: 'Website (optional)',
            hint: 'e.g. wholefoods.com',
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const ValueKey('merchant_phone'),
            controller: _phone,
            label: 'Phone (optional)',
            hint: 'e.g. +1 555 0100',
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const ValueKey('merchant_email'),
            controller: _email,
            label: 'Email (optional)',
            hint: 'e.g. hello@example.com',
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const ValueKey('merchant_notes'),
            controller: _notes,
            label: 'Notes (optional)',
            hint: 'e.g. Weekly groceries',
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Active',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Show this merchant in lists and totals.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Switch(
                value: _active,
                onChanged: (value) => setState(() => _active = value),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: widget.merchant == null ? 'Add merchant' : 'Save changes',
            loading: _saving,
            onPressed: _save,
          ),
        ],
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
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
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
