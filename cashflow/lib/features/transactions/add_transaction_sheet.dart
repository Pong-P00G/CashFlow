import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../../models/enums.dart';
import '../../widgets/confirm_dialog.dart';
import 'widgets/transaction_form.dart';

/// Opens the quick-add transaction sheet. Presets let entry points prefill
/// the type, account, category or date.
Future<void> showAddTransactionSheet(
  BuildContext context, {
  TransactionType? type,
  int? accountId,
  int? categoryId,
  DateTime? date,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Dismissal goes through the PopScope guard so dirty forms ask first.
    enableDrag: false,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => AddTransactionSheet(
      initialType: type,
      initialAccountId: accountId,
      initialCategoryId: categoryId,
      initialDate: date,
    ),
  );
}

class AddTransactionSheet extends StatefulWidget {
  const AddTransactionSheet({
    super.key,
    this.initialType,
    this.initialAccountId,
    this.initialCategoryId,
    this.initialDate,
  });

  final TransactionType? initialType;
  final int? initialAccountId;
  final int? initialCategoryId;
  final DateTime? initialDate;

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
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
      if (mounted) Navigator.of(context).pop();
    });
  }

  void _onSaved() {
    setState(() {
      _allowClose = true;
      _dirty = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final available =
        media.size.height - media.padding.top - media.viewInsets.bottom;
    final maxHeight = available > 0
        ? available * 0.94
        : media.size.height * 0.9;

    return PopScope(
      canPop: _allowClose || !_dirty,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || _allowClose) return;
        _confirmDiscard();
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: ScaffoldMessenger(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              resizeToAvoidBottomInset: false,
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(top: 10, bottom: 4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Add transaction',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          style: IconButton.styleFrom(
                            backgroundColor:
                                theme.colorScheme.surfaceContainerLow,
                          ),
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Expanded(
                    child: TransactionForm(
                      compact: true,
                      initialType: widget.initialType,
                      initialAccountId: widget.initialAccountId,
                      initialCategoryId: widget.initialCategoryId,
                      initialDate: widget.initialDate,
                      onSaved: _onSaved,
                      onDirtyChanged: (value) {
                        if (!mounted) return;
                        setState(() => _dirty = value);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
