import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../models/investment.dart';
import '../../providers/investment_providers.dart';
import '../../providers/settings_providers.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';

/// Opens the add/edit investment form as a modal bottom sheet.
Future<bool?> showInvestmentFormSheet(
  BuildContext context, {
  InvestmentModel? investment,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => InvestmentFormSheet(investment: investment),
  );
}

class InvestmentFormSheet extends StatelessWidget {
  const InvestmentFormSheet({super.key, this.investment});

  final InvestmentModel? investment;

  @override
  Widget build(BuildContext context) {
    return _SheetSurface(
      title: investment == null ? 'Add investment' : 'Edit investment',
      child: InvestmentForm(investment: investment),
    );
  }
}

/// Full-page variant used by the `/investments/add` route.
class InvestmentFormScreen extends StatelessWidget {
  const InvestmentFormScreen({super.key, this.investment});

  final InvestmentModel? investment;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(investment == null ? 'Add investment' : 'Edit investment'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          28 + MediaQuery.paddingOf(context).bottom,
        ),
        child: InvestmentForm(investment: investment),
      ),
    );
  }
}

class InvestmentForm extends ConsumerStatefulWidget {
  const InvestmentForm({super.key, this.investment});

  final InvestmentModel? investment;

  @override
  ConsumerState<InvestmentForm> createState() => _InvestmentFormState();
}

class _InvestmentFormState extends ConsumerState<InvestmentForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ticker;
  late final TextEditingController _name;
  late final TextEditingController _shares;
  late final TextEditingController _buyPrice;
  late final TextEditingController _currentPrice;
  late final TextEditingController _note;
  InvestmentType _type = InvestmentType.stock;
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final investment = widget.investment;
    _ticker = TextEditingController(text: investment?.ticker ?? '');
    _name = TextEditingController(text: investment?.name ?? '');
    _shares = TextEditingController(
      text: investment == null ? '' : _numberText(investment.shares),
    );
    _buyPrice = TextEditingController(
      text: investment == null ? '' : _numberText(investment.buyPrice),
    );
    _currentPrice = TextEditingController(
      text: investment == null ? '' : _numberText(investment.currentPrice),
    );
    _note = TextEditingController(text: investment?.note ?? '');
    if (investment != null) {
      _type = investment.type;
      _date = investment.addedDate;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _name.dispose();
    _shares.dispose();
    _buyPrice.dispose();
    _currentPrice.dispose();
    _note.dispose();
    super.dispose();
  }

  static String _numberText(double value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    var text = value.toStringAsFixed(6);
    text = text.replaceFirst(RegExp(r'0+$'), '');
    return text.replaceFirst(RegExp(r'\.$'), '');
  }

  static double? _parseNumber(String? value) {
    final text = (value ?? '').trim().replaceAll(',', '');
    return double.tryParse(text);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    final shares = _parseNumber(_shares.text);
    final buyPrice = _parseNumber(_buyPrice.text);
    final currentPrice = _parseNumber(_currentPrice.text);
    if (shares == null || buyPrice == null || currentPrice == null) return;

    final ticker = _ticker.text.trim().toUpperCase();
    final rawName = _name.text.trim();
    final name = rawName.isEmpty ? ticker : rawName;
    final rawNote = _note.text.trim();
    final note = rawNote.isEmpty ? null : rawNote;

    setState(() => _saving = true);
    try {
      final controller = ref.read(investmentControllerProvider.notifier);
      final existing = widget.investment;
      if (existing == null) {
        final currency = ref.read(settingsControllerProvider).currencyCode;
        await controller.create(
          ticker: ticker,
          name: name,
          type: _type,
          shares: shares,
          buyPrice: buyPrice,
          currentPrice: currentPrice,
          currency: currency,
          addedDate: _date,
          note: note,
        );
      } else {
        await controller.updateInvestment(
          InvestmentModel(
            id: existing.id,
            ticker: ticker,
            name: name,
            type: _type,
            shares: shares,
            buyPrice: buyPrice,
            currentPrice: currentPrice,
            currency: existing.currency,
            addedDate: _date,
            note: note,
          ),
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not save this investment. Try again.',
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
            key: const ValueKey('investment_ticker'),
            controller: _ticker,
            label: 'Ticker',
            hint: 'e.g. AAPL or BTC',
            textCapitalization: TextCapitalization.characters,
            validator: (value) => (value == null || value.trim().isEmpty)
                ? 'Enter a ticker symbol'
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const ValueKey('investment_name'),
            controller: _name,
            label: 'Name (optional)',
            hint: 'e.g. Apple Inc.',
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<InvestmentType>(
            initialValue: _type,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Type'),
            items: [
              for (final type in InvestmentType.values)
                DropdownMenuItem(
                  value: type,
                  child: Text(type.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _type = value);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppTextField(
                  key: const ValueKey('investment_shares'),
                  controller: _shares,
                  label: 'Shares',
                  hint: '0.00',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  validator: (value) {
                    final parsed = _parseNumber(value);
                    return parsed == null || parsed <= 0
                        ? 'Enter shares above zero'
                        : null;
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppTextField(
                  key: const ValueKey('investment_buy_price'),
                  controller: _buyPrice,
                  label: 'Buy price',
                  hint: '0.00',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  validator: (value) {
                    final parsed = _parseNumber(value);
                    return parsed == null || parsed <= 0
                        ? 'Enter a price above zero'
                        : null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const ValueKey('investment_current_price'),
            controller: _currentPrice,
            label: 'Current price',
            hint: '0.00',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            validator: (value) {
              final parsed = _parseNumber(value);
              return parsed == null || parsed <= 0
                  ? 'Enter the current price'
                  : null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          InkWell(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            onTap: _pickDate,
            child: InputDecorator(
              decoration: const InputDecoration(labelText: 'Purchase date'),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      Formatters.date(_date),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const ValueKey('investment_note'),
            controller: _note,
            label: 'Note (optional)',
            hint: 'e.g. Long-term hold',
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: widget.investment == null
                ? 'Add investment'
                : 'Save changes',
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
