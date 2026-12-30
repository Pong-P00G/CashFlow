import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/transaction_suggestions.dart';
import '../../../models/account.dart';
import '../../../models/category.dart';
import '../../../models/currency.dart';
import '../../../models/enums.dart';
import '../../../models/transaction.dart';
import '../../../models/workspace.dart';
import '../../../providers/core_providers.dart';
import '../../../providers/finance_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/transaction_defaults.dart';
import '../../../providers/workspace_providers.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_snackbar.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/category_badge.dart';
import '../../../widgets/primary_button.dart';
import '../../categories/category_dialogs.dart';
import 'transaction_pickers.dart';

/// Compact composer used for both adding and editing a transaction.
///
/// It can live inside the quick-add bottom sheet or a full screen. The body
/// scrolls while the save footer stays pinned above the keyboard.
class TransactionForm extends ConsumerStatefulWidget {
  const TransactionForm({
    super.key,
    this.existing,
    this.initialType,
    this.initialAccountId,
    this.initialCategoryId,
    this.initialDate,
    this.onSaved,
    this.onDirtyChanged,
    this.compact = false,
  });

  final TransactionModel? existing;

  /// Entry-point presets for a new transaction.
  final TransactionType? initialType;
  final int? initialAccountId;
  final int? initialCategoryId;
  final DateTime? initialDate;

  final VoidCallback? onSaved;

  /// Called when the form transitions between clean and dirty states.
  final ValueChanged<bool>? onDirtyChanged;
  final bool compact;

  @override
  ConsumerState<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends ConsumerState<TransactionForm> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _amountFocus = FocusNode();
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _merchantController;
  late final TextEditingController _noteController;
  late final TextEditingController _newTagController;

  late TransactionType _type;
  int? _accountId;
  int? _categoryId;
  int? _destinationId;
  PaymentMethod? _paymentMethod;
  late DateTime _date;
  bool _detailsExpanded = false;
  bool _saving = false;
  bool _dirty = false;
  String? _error;
  String? _tagError;

  final Set<int> _selectedTagIds = {};
  final Map<int, int> _tagLinkIds = {};
  List<TagRecord> _extraTags = [];
  bool _creatingTag = false;
  bool _linksHydrated = false;
  bool _paymentExpansionChecked = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final defaults = ref.read(transactionDefaultsProvider);
    _type = existing?.type ?? widget.initialType ?? TransactionType.expense;
    _accountId =
        existing?.accountId ??
        widget.initialAccountId ??
        defaults.lastAccountId();
    _categoryId = existing?.categoryId ?? widget.initialCategoryId;
    _destinationId = existing?.destinationAccountId;
    _paymentMethod = existing?.paymentMethod;
    _date = existing?.transactionDate ?? widget.initialDate ?? DateTime.now();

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
    _newTagController = TextEditingController();

    if (existing != null) {
      final workspace = ref.read(workspaceControllerProvider).value;
      if (workspace != null) {
        _applyTagLinks(workspace.transactionTags, existing.id);
      } else {
        ref.listenManual(workspaceControllerProvider, (_, next) {
          final data = next.value;
          if (data == null || _linksHydrated || !mounted) return;
          setState(() {
            _applyTagLinks(data.transactionTags, existing.id);
            if (_selectedTagIds.isNotEmpty) _detailsExpanded = true;
          });
        });
      }
    }

    final hasMerchant = existing?.merchantName?.trim().isNotEmpty ?? false;
    final hasNote = existing?.note?.trim().isNotEmpty ?? false;
    _detailsExpanded =
        existing != null &&
        (hasMerchant || hasNote || _selectedTagIds.isNotEmpty);
  }

  void _applyTagLinks(List<TransactionTagRecord> links, int transactionId) {
    if (_linksHydrated) return;
    _linksHydrated = true;
    for (final link in links) {
      if (link.transactionId == transactionId) {
        _selectedTagIds.add(link.tagId);
        _tagLinkIds[link.tagId] = link.transactionTagId;
      }
    }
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
    _newTagController.dispose();
    _amountFocus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _markDirty() {
    if (_dirty) return;
    setState(() => _dirty = true);
    widget.onDirtyChanged?.call(true);
  }

  void _setClean() {
    final wasDirty = _dirty;
    setState(() {
      _saving = false;
      _dirty = false;
    });
    if (wasDirty) widget.onDirtyChanged?.call(false);
  }

  /// Active accounts, plus the account of a transaction being edited so an
  /// archived account can still be displayed and preserved.
  List<Account> _usableAccounts([List<Account>? source]) {
    final all =
        source ??
        ref.read(accountsControllerProvider).value ??
        const <Account>[];
    final result = all.where((item) => !item.isArchived).toList();
    final existing = widget.existing;
    if (existing != null &&
        !result.any((item) => item.accountId == existing.accountId)) {
      for (final item in all) {
        if (item.accountId == existing.accountId) {
          result.add(item);
          break;
        }
      }
    }
    return result;
  }

  /// Active categories for [type], plus the transaction's own category when
  /// editing so an archived category can be preserved.
  List<Category> _usableCategories(
    TransactionType type, [
    List<Category>? source,
  ]) {
    final all =
        source ??
        ref.read(categoriesControllerProvider).value ??
        const <Category>[];
    final result = all
        .where(
          (item) => !item.isArchived && item.categoryType.value == type.value,
        )
        .toList();
    final existing = widget.existing;
    if (existing != null &&
        existing.type == type &&
        !result.any((item) => item.categoryId == existing.categoryId)) {
      for (final item in all) {
        if (item.categoryId == existing.categoryId) {
          result.add(item);
          break;
        }
      }
    }
    return result;
  }

  int? _resolvedAccountId(List<Account> accounts) {
    bool has(int? id) =>
        id != null && accounts.any((item) => item.accountId == id);
    if (has(_accountId)) return _accountId;
    if (widget.existing != null) return null;
    if (has(widget.initialAccountId)) return widget.initialAccountId;
    final last = ref.read(transactionDefaultsProvider).lastAccountId();
    if (has(last)) return last;
    if (accounts.length == 1) return accounts.single.accountId;
    return null;
  }

  int? _resolvedCategoryId(List<Category> categories) {
    final id = _categoryId;
    if (id != null && categories.any((item) => item.categoryId == id)) {
      return id;
    }
    if (widget.existing != null) return null;
    final preset = widget.initialCategoryId;
    if (preset != null && categories.any((item) => item.categoryId == preset)) {
      return preset;
    }
    if (categories.length == 1) return categories.single.categoryId;
    return null;
  }

  int? _resolvedDestinationId(List<Account> accounts, int? sourceId) {
    final id = _destinationId;
    if (id == null || id == sourceId) return null;
    if (accounts.any((item) => item.accountId == id)) return id;
    return null;
  }

  List<TagRecord> _mergeTags(List<TagRecord> workspaceTags) {
    final byId = <int, TagRecord>{};
    for (final tag in workspaceTags) {
      byId[tag.tagId] = tag;
    }
    for (final tag in _extraTags) {
      byId[tag.tagId] = tag;
    }
    final result = byId.values.toList()
      ..sort(
        (a, b) => a.tagName.toLowerCase().compareTo(b.tagName.toLowerCase()),
      );
    return result;
  }

  void _onTypeChanged(TransactionType next) {
    if (next == _type) return;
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
    _markDirty();
  }

  static bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _selectDay(DateTime day) {
    final next = DateTime(
      day.year,
      day.month,
      day.day,
      _date.hour,
      _date.minute,
    );
    setState(() {
      _date = next;
      _error = null;
    });
    _markDirty();
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(DateTime(now.year + 5, 12, 31)) ? now : _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (picked == null || !mounted) return;
    _selectDay(picked);
  }

  Future<void> _pickAccount({required bool destination}) async {
    FocusScope.of(context).unfocus();
    final accounts = _usableAccounts();
    final sourceId = _resolvedAccountId(accounts);
    final picked = await showAccountPickerSheet(
      context,
      title: destination
          ? 'To account'
          : (_type == TransactionType.transfer
                ? 'From account'
                : 'Choose account'),
      selectedAccountId: destination
          ? _resolvedDestinationId(accounts, sourceId)
          : sourceId,
      excludedAccountIds: destination && sourceId != null
          ? {sourceId}
          : const <int>{},
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (destination) {
        _destinationId = picked.accountId;
      } else {
        if (picked.accountId != sourceId) {
          final existing = widget.existing;
          _paymentMethod =
              existing != null && picked.accountId == existing.accountId
              ? existing.paymentMethod
              : null;
        }
        _accountId = picked.accountId;
        if (_destinationId == picked.accountId) _destinationId = null;
      }
      _error = null;
    });
    _markDirty();
  }

  Future<void> _pickCategory() async {
    FocusScope.of(context).unfocus();
    final picked = await showCategoryPickerSheet(
      context,
      transactionType: _type,
      selectedCategoryId: _resolvedCategoryId(_usableCategories(_type)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _categoryId = picked.categoryId;
      _error = null;
    });
    _markDirty();
  }

  Future<void> _createCategory() async {
    final created = await showCategoryFormDialog(
      context,
      initialType: TransactionSuggestions.categoryTypeFor(_type),
    );
    if (created == null || !mounted) return;
    setState(() {
      _categoryId = created.categoryId;
      _error = null;
    });
    _markDirty();
  }

  Future<void> _addTag() async {
    final name = _newTagController.text.trim();
    if (name.isEmpty || _creatingTag) return;
    final known = _mergeTags(ref.read(tagsProvider));
    for (final tag in known) {
      if (tag.tagName.toLowerCase() == name.toLowerCase()) {
        _newTagController.clear();
        setState(() {
          _selectedTagIds.add(tag.tagId);
          _tagError = null;
        });
        _markDirty();
        return;
      }
    }
    setState(() {
      _creatingTag = true;
      _tagError = null;
    });
    try {
      final created = await ref.read(tagServiceProvider).create(name);
      if (!mounted) return;
      ref.read(workspaceControllerProvider.notifier).addTag(created);
      setState(() {
        _extraTags = [..._extraTags, created];
        _selectedTagIds.add(created.tagId);
        _creatingTag = false;
      });
      _newTagController.clear();
      _markDirty();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _creatingTag = false;
        _tagError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _creatingTag = false;
        _tagError = 'Could not create the tag. Try again.';
      });
    }
  }

  void _toggleTag(int tagId) {
    setState(() {
      if (!_selectedTagIds.add(tagId)) _selectedTagIds.remove(tagId);
      _tagError = null;
    });
    _markDirty();
  }

  Future<void> _syncTags(int transactionId) async {
    final service = ref.read(tagServiceProvider);
    final selected = _selectedTagIds.toSet();
    for (final entry in _tagLinkIds.entries.toList()) {
      if (selected.contains(entry.key)) continue;
      await service.unlink(entry.value);
      _tagLinkIds.remove(entry.key);
    }
    for (final tagId in selected) {
      if (_tagLinkIds.containsKey(tagId)) continue;
      final link = await service.link(
        transactionId: transactionId,
        tagId: tagId,
      );
      _tagLinkIds[tagId] = link.transactionTagId;
    }
  }

  static List<TransactionTagRecord> _linksFromMap(
    int transactionId,
    Map<int, int> linkIds,
  ) {
    return [
      for (final entry in linkIds.entries)
        TransactionTagRecord(
          transactionTagId: entry.value,
          transactionId: transactionId,
          tagId: entry.key,
        ),
    ];
  }

  void _showSavedSnackBar({
    required bool isEdit,
    required TransactionModel saved,
    required bool rootMessenger,
    required Map<int, int> originalLinkIds,
    required Map<int, int> savedLinkIds,
  }) {
    final messenger = rootMessenger
        ? context.findRootAncestorStateOfType<ScaffoldMessengerState>() ??
              ScaffoldMessenger.of(context)
        : ScaffoldMessenger.of(context);
    final scheme = Theme.of(context).colorScheme;
    final controller = ref.read(transactionsControllerProvider.notifier);
    final workspace = ref.read(workspaceControllerProvider.notifier);
    final tagService = ref.read(tagServiceProvider);
    final existing = widget.existing;
    showAppSnackBar(
      context,
      isEdit ? 'Transaction updated' : 'Transaction added',
      rootNavigator: rootMessenger,
      actionLabel: 'Undo',
      onAction: () async {
        try {
          if (isEdit && existing != null) {
            await controller.updateTransaction(existing.id, existing.toInput());
            for (final entry in savedLinkIds.entries) {
              if (originalLinkIds[entry.key] == entry.value) continue;
              await tagService.unlink(entry.value);
            }
            for (final entry in originalLinkIds.entries) {
              if (savedLinkIds[entry.key] == entry.value) continue;
              await tagService.link(
                transactionId: existing.id,
                tagId: entry.key,
              );
            }
            workspace.replaceTransactionTags(
              existing.id,
              _linksFromMap(existing.id, originalLinkIds),
            );
          } else {
            await controller.delete(saved.id);
            workspace.replaceTransactionTags(saved.id, const []);
          }
          messenger.hideCurrentSnackBar();
          messenger.showSnackBar(
            SnackBar(
              content: Text(isEdit ? 'Change undone' : 'Transaction undone'),
            ),
          );
        } on ApiException catch (error) {
          messenger.hideCurrentSnackBar();
          messenger.showSnackBar(
            SnackBar(
              content: Text(error.message),
              backgroundColor: scheme.error,
            ),
          );
        } catch (_) {
          messenger.hideCurrentSnackBar();
          messenger.showSnackBar(
            SnackBar(
              content: const Text('Could not undo. Try again.'),
              backgroundColor: scheme.error,
            ),
          );
        }
      },
    );
  }

  void _resetForAnother() {
    _amountController.clear();
    _descriptionController.clear();
    _merchantController.clear();
    _noteController.clear();
    _newTagController.clear();
    _selectedTagIds.clear();
    _tagLinkIds.clear();
    _amountFocus.requestFocus();
    setState(() {
      _categoryId = null;
      _destinationId = null;
      _date = DateTime.now();
      _detailsExpanded = false;
      _saving = false;
      _error = null;
      _tagError = null;
      _dirty = false;
    });
    widget.onDirtyChanged?.call(false);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _submit({bool addAnother = false}) async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final formValid = _formKey.currentState?.validate() ?? false;

    final amount = double.tryParse(_amountController.text.trim());
    final accounts = _usableAccounts();
    final categories = _usableCategories(_type);
    final accountId = _resolvedAccountId(accounts);
    final categoryId = _resolvedCategoryId(categories);
    final isTransfer = _type == TransactionType.transfer;
    final destinationId = isTransfer
        ? _resolvedDestinationId(accounts, accountId)
        : null;

    String? validationError;
    if (amount == null || amount <= 0) {
      validationError = 'Enter an amount greater than zero.';
    } else if (accountId == null) {
      validationError = isTransfer
          ? 'Choose a source account.'
          : 'Choose an account.';
    } else if (isTransfer &&
        (destinationId == null || destinationId == accountId)) {
      validationError = 'Choose a destination account that is different.';
    } else if (categoryId == null) {
      validationError = categories.isEmpty
          ? (isTransfer
                ? 'Create a transfer category first.'
                : 'Create a category first.')
          : (isTransfer ? 'Choose a transfer category.' : 'Choose a category.');
    }

    if (!formValid || validationError != null) {
      setState(() => _error = validationError);
      return;
    }
    if (amount == null || accountId == null || categoryId == null) return;

    final account = accounts.firstWhere((item) => item.accountId == accountId);
    final effectivePayment =
        _paymentMethod ??
        ref.read(transactionDefaultsProvider).defaultPaymentFor(account);
    final input = TransactionInput(
      accountId: accountId,
      categoryId: categoryId,
      destinationAccountId: destinationId,
      type: _type,
      amount: amount,
      currencyCode: account.currencyCode,
      paymentMethod: effectivePayment,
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
      final existing = widget.existing;
      final TransactionModel saved;
      if (existing == null) {
        saved = await controller.create(input);
      } else {
        saved = await controller.updateTransaction(existing.id, input);
      }
      if (!mounted) return;

      await ref
          .read(transactionDefaultsProvider)
          .remember(
            accountId: account.accountId,
            paymentMethod: effectivePayment,
          );
      if (!mounted) return;

      final originalLinkIds = Map<int, int>.from(_tagLinkIds);
      String? tagFailure;
      try {
        await _syncTags(saved.id);
      } catch (_) {
        tagFailure = 'Transaction saved, but tags could not be updated.';
      }
      if (!mounted) return;
      final savedLinkIds = Map<int, int>.from(_tagLinkIds);
      ref
          .read(workspaceControllerProvider.notifier)
          .replaceTransactionTags(
            saved.id,
            _linksFromMap(saved.id, savedLinkIds),
          );

      final keepOpen = addAnother && existing == null;
      _showSavedSnackBar(
        isEdit: existing != null,
        saved: saved,
        rootMessenger: !keepOpen,
        originalLinkIds: originalLinkIds,
        savedLinkIds: savedLinkIds,
      );
      if (tagFailure != null) {
        showAppSnackBar(
          context,
          tagFailure,
          isError: true,
          rootNavigator: !keepOpen,
        );
      }

      if (keepOpen) {
        _resetForAnother();
      } else {
        _setClean();
        widget.onSaved?.call();
      }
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
    final accountsValue = ref.watch(accountsControllerProvider).value;
    final allAccounts = accountsValue ?? const <Account>[];
    final accounts = _usableAccounts(allAccounts);
    final allCategories =
        ref.watch(categoriesControllerProvider).value ?? const <Category>[];
    final transactions = ref.watch(sortedTransactionsProvider);
    final settings = ref.watch(settingsControllerProvider);
    final balances = ref.watch(accountBalancesProvider);
    final workspaceTags = ref.watch(tagsProvider);
    final tags = _mergeTags(workspaceTags);

    final effectiveAccountId = _resolvedAccountId(accounts);
    Account? account;
    for (final item in accounts) {
      if (item.accountId == effectiveAccountId) {
        account = item;
        break;
      }
    }
    final effectivePayment =
        _paymentMethod ??
        ref.read(transactionDefaultsProvider).defaultPaymentFor(account);
    final categories = _usableCategories(_type, allCategories);
    final effectiveCategoryId = _resolvedCategoryId(categories);
    final isTransfer = _type == TransactionType.transfer;
    final effectiveDestinationId = isTransfer
        ? _resolvedDestinationId(accounts, effectiveAccountId)
        : null;
    Account? destination;
    for (final item in accounts) {
      if (item.accountId == effectiveDestinationId) {
        destination = item;
        break;
      }
    }
    final currencyCode = account?.currencyCode ?? settings.currencyCode;
    final existing = widget.existing;
    final isEditing = existing != null;

    if (existing != null &&
        !_paymentExpansionChecked &&
        accountsValue != null) {
      _paymentExpansionChecked = true;
      Account? existingAccount;
      for (final item in allAccounts) {
        if (item.accountId == existing.accountId) {
          existingAccount = item;
          break;
        }
      }
      if (existing.paymentMethod !=
          ref
              .read(transactionDefaultsProvider)
              .defaultPaymentFor(existingAccount)) {
        _detailsExpanded = true;
      }
    }

    final rankedCategories = TransactionSuggestions.rankedCategories(
      categories: allCategories,
      transactions: transactions,
      type: _type,
    );
    Category? selectedCategory;
    for (final item in categories) {
      if (item.categoryId == effectiveCategoryId) {
        selectedCategory = item;
        break;
      }
    }

    final descriptionText = _descriptionController.text;
    final descriptionSuggestions =
        TransactionSuggestions.descriptionSuggestions(
          transactions: transactions,
          type: _type,
          query: descriptionText.trim(),
        );
    final suggestedCategoryId = TransactionSuggestions.categorySuggestion(
      description: descriptionText,
      transactions: transactions,
      categories: allCategories,
      type: _type,
    );
    Category? suggestedCategory;
    if (suggestedCategoryId != null &&
        suggestedCategoryId != effectiveCategoryId) {
      for (final item in rankedCategories) {
        if (item.categoryId == suggestedCategoryId) {
          suggestedCategory = item;
          break;
        }
      }
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final isToday = _isSameDay(_date, today);
    final isYesterday = _isSameDay(_date, yesterday);
    final isCustomDate = !isToday && !isYesterday;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(16, widget.compact ? 4 : 12, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _TypeSelector(
                    selected: _type,
                    enabled: !_saving,
                    onChanged: _onTypeChanged,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _buildAmountField(context, currencyCode),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    key: const Key('transaction-description-field'),
                    controller: _descriptionController,
                    label: 'Description (optional)',
                    hint: 'Lunch with friends',
                    textInputAction: TextInputAction.next,
                    enabled: !_saving,
                    onChanged: (_) {
                      setState(() {});
                      _markDirty();
                    },
                  ),
                  if (descriptionSuggestions.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final suggestion in descriptionSuggestions)
                          ActionChip(
                            key: ValueKey('description-suggestion-$suggestion'),
                            label: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 230),
                              child: Text(
                                suggestion,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            onPressed: _saving
                                ? null
                                : () {
                                    _descriptionController.text = suggestion;
                                    _descriptionController.selection =
                                        TextSelection.collapsed(
                                          offset: suggestion.length,
                                        );
                                    setState(() {});
                                    _markDirty();
                                  },
                          ),
                      ],
                    ),
                  ],
                  if (suggestedCategory != null) ...[
                    const SizedBox(height: 8),
                    _SuggestedCategoryBanner(
                      category: suggestedCategory,
                      enabled: !_saving,
                      onUse: () {
                        setState(() {
                          _categoryId = suggestedCategory!.categoryId;
                          _error = null;
                        });
                        _markDirty();
                      },
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  _SectionLabel(isTransfer ? 'From account' : 'Account'),
                  const SizedBox(height: 6),
                  _AccountSelector(
                    key: const Key('account-selector'),
                    label: isTransfer ? 'From account' : 'Account',
                    account: account,
                    balance: account == null
                        ? null
                        : balances[account.accountId] ?? account.openingBalance,
                    placeholder: isTransfer
                        ? 'Choose source account'
                        : 'Choose account',
                    icon: isTransfer
                        ? Icons.logout_rounded
                        : Icons.account_balance_wallet_outlined,
                    enabled: !_saving,
                    onTap: () => _pickAccount(destination: false),
                  ),
                  if (isTransfer) ...[
                    const SizedBox(height: 12),
                    _SectionLabel('To account'),
                    const SizedBox(height: 6),
                    _AccountSelector(
                      key: const Key('destination-account-selector'),
                      label: 'To account',
                      account: destination,
                      balance: destination == null
                          ? null
                          : balances[destination.accountId] ??
                                destination.openingBalance,
                      placeholder: 'Choose destination account',
                      icon: Icons.login_rounded,
                      enabled: !_saving,
                      onTap: () => _pickAccount(destination: true),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  _SectionLabel(isTransfer ? 'Transfer category' : 'Category'),
                  const SizedBox(height: 6),
                  if (rankedCategories.isEmpty)
                    _EmptyCategoriesCard(
                      isTransfer: isTransfer,
                      type: _type,
                      enabled: !_saving,
                      onCreate: _createCategory,
                    )
                  else
                    _buildCategoryTiles(
                      context,
                      ranked: rankedCategories,
                      selected: selectedCategory,
                      selectedId: effectiveCategoryId,
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  const _SectionLabel('Date'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        key: const Key('date-today-chip'),
                        label: const Text('Today'),
                        selected: isToday,
                        onSelected: _saving ? null : (_) => _selectDay(today),
                      ),
                      ChoiceChip(
                        key: const Key('date-yesterday-chip'),
                        label: const Text('Yesterday'),
                        selected: isYesterday,
                        onSelected: _saving
                            ? null
                            : (_) => _selectDay(yesterday),
                      ),
                      ChoiceChip(
                        key: const Key('date-custom-chip'),
                        avatar: const Icon(
                          Icons.calendar_today_outlined,
                          size: 16,
                        ),
                        label: Text(
                          isCustomDate ? Formatters.date(_date) : 'Pick date',
                        ),
                        selected: isCustomDate,
                        onSelected: _saving ? null : (_) => _pickDate(),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _buildMoreDetails(
                    context,
                    isTransfer: isTransfer,
                    account: account,
                    effectivePayment: effectivePayment,
                    tags: tags,
                  ),
                ],
              ),
            ),
          ),
          _buildFooter(context, isEditing: isEditing, isTransfer: isTransfer),
        ],
      ),
    );
  }

  Widget _buildAmountField(BuildContext context, String currencyCode) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final info = AppCurrency.byCode(currencyCode);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Amount',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Text(
                info.code,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          key: const Key('transaction-amount-field'),
          controller: _amountController,
          focusNode: _amountFocus,
          autofocus: widget.existing == null,
          enabled: !_saving,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          ],
          style: theme.textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: AppTypography.tabularFigures,
          ),
          onChanged: (_) {
            _markDirty();
            if (_error != null) setState(() => _error = null);
          },
          validator: (value) {
            final text = value?.trim() ?? '';
            if (text.isEmpty) return 'Enter an amount.';
            final parsed = double.tryParse(text);
            if (parsed == null || parsed <= 0) {
              return 'Enter an amount greater than zero.';
            }
            return null;
          },
          decoration: InputDecoration(
            hintText: '0.00',
            prefixText: '${info.symbol} ',
            prefixStyle: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.onSurfaceVariant,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryTiles(
    BuildContext context, {
    required List<Category> ranked,
    required Category? selected,
    required int? selectedId,
  }) {
    final tiles = ranked.take(7).toList();
    if (selected != null &&
        !tiles.any((item) => item.categoryId == selected.categoryId)) {
      if (tiles.length == 7) tiles.removeLast();
      tiles.insert(0, selected);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 8.0;
        final width = (constraints.maxWidth - spacing * 3) / 4;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final category in tiles)
              SizedBox(
                width: width,
                child: _CategoryTile(
                  key: ValueKey('category-tile-${category.categoryId}'),
                  category: category,
                  selected: category.categoryId == selectedId,
                  onTap: _saving
                      ? null
                      : () {
                          setState(() {
                            _categoryId = category.categoryId;
                            _error = null;
                          });
                          _markDirty();
                        },
                ),
              ),
            SizedBox(
              width: width,
              child: _AllCategoriesTile(
                key: const Key('all-categories-tile'),
                onTap: _saving ? null : _pickCategory,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMoreDetails(
    BuildContext context, {
    required bool isTransfer,
    required Account? account,
    required PaymentMethod effectivePayment,
    required List<TagRecord> tags,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final extras = <String>[];
    if (_merchantController.text.trim().isNotEmpty) extras.add('merchant');
    if (_noteController.text.trim().isNotEmpty) extras.add('note');
    if (_selectedTagIds.isNotEmpty) {
      final count = _selectedTagIds.length;
      extras.add('$count tag${count == 1 ? '' : 's'}');
    }
    final String subtitle;
    if (extras.isEmpty) {
      subtitle = isTransfer
          ? 'Merchant, note, tags'
          : '${effectivePayment.label} · Merchant, note, tags';
    } else {
      subtitle = isTransfer
          ? extras.join(' · ')
          : '${effectivePayment.label} · ${extras.join(' · ')}';
    }

    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        side: BorderSide(color: scheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Semantics(
            button: true,
            expanded: _detailsExpanded,
            label: 'More details',
            child: InkWell(
              key: const Key('more-details-toggle'),
              onTap: () => setState(() => _detailsExpanded = !_detailsExpanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'More details',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      _detailsExpanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_detailsExpanded) ...[
            Divider(height: 1, color: scheme.outlineVariant),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!isTransfer) ...[
                    Text(
                      'Payment method',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<PaymentMethod>(
                      key: ValueKey(
                        'payment-$effectivePayment-${account?.accountId}',
                      ),
                      initialValue: effectivePayment,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.payments_outlined, size: 20),
                      ),
                      items: [
                        for (final method in PaymentMethod.values)
                          DropdownMenuItem(
                            value: method,
                            child: Text(
                              method.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) {
                              if (value == null) return;
                              setState(() {
                                _paymentMethod = value;
                                _error = null;
                              });
                              _markDirty();
                            },
                    ),
                    const SizedBox(height: 12),
                  ],
                  AppTextField(
                    key: const Key('transaction-merchant-field'),
                    controller: _merchantController,
                    label: 'Merchant (optional)',
                    hint: 'Store or payee',
                    textInputAction: TextInputAction.next,
                    enabled: !_saving,
                    onChanged: (_) {
                      setState(() {});
                      _markDirty();
                    },
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    key: const Key('transaction-note-field'),
                    controller: _noteController,
                    label: 'Note (optional)',
                    hint: 'Add details',
                    maxLines: 2,
                    enabled: !_saving,
                    onChanged: (_) {
                      setState(() {});
                      _markDirty();
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildTags(context, tags),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTags(BuildContext context, List<TagRecord> tags) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tags (optional)',
          style: theme.textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        if (tags.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final tag in tags)
                FilterChip(
                  key: ValueKey('tag-chip-${tag.tagId}'),
                  label: Text(tag.tagName),
                  selected: _selectedTagIds.contains(tag.tagId),
                  onSelected: _saving ? null : (_) => _toggleTag(tag.tagId),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('new-tag-field'),
                controller: _newTagController,
                enabled: !_saving && !_creatingTag,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addTag(),
                decoration: const InputDecoration(
                  hintText: 'Add a tag',
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              key: const Key('add-tag-button'),
              tooltip: 'Add tag',
              onPressed: _saving || _creatingTag ? null : _addTag,
              style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
              icon: _creatingTag
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add_rounded),
            ),
          ],
        ),
        if (_tagError != null) ...[
          const SizedBox(height: 6),
          Text(
            _tagError!,
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
          ),
        ],
      ],
    );
  }

  Widget _buildFooter(
    BuildContext context, {
    required bool isEditing,
    required bool isTransfer,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final saveLabel = isEditing
        ? 'Save changes'
        : isTransfer
        ? 'Save transfer'
        : 'Save';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) ...[
              AppCard(
                color: scheme.error.withValues(alpha: 0.08),
                borderSide: BorderSide(
                  color: scheme.error.withValues(alpha: 0.3),
                ),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                shadow: const <BoxShadow>[],
                padding: const EdgeInsets.all(10),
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
              const SizedBox(height: 8),
            ],
            PrimaryButton(
              key: const Key('save-transaction-button'),
              label: saveLabel,
              loading: _saving,
              onPressed: _saving ? null : () => _submit(),
            ),
            if (!isEditing) ...[
              const SizedBox(height: 2),
              TextButton.icon(
                key: const Key('save-another-button'),
                onPressed: _saving ? null : () => _submit(addAnother: true),
                style: TextButton.styleFrom(minimumSize: const Size(0, 44)),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Save & add another'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.labelMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _SuggestedCategoryBanner extends StatelessWidget {
  const _SuggestedCategoryBanner({
    required this.category,
    required this.enabled,
    required this.onUse,
  });

  final Category category;
  final bool enabled;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          CategoryBadge(
            icon: category.icon,
            colorHex: category.color,
            size: 28,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Suggested: ${category.categoryName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            key: const Key('use-suggested-category'),
            onPressed: enabled ? onUse : null,
            style: TextButton.styleFrom(minimumSize: const Size(48, 40)),
            child: const Text('Use'),
          ),
        ],
      ),
    );
  }
}

class _AccountSelector extends StatelessWidget {
  const _AccountSelector({
    super.key,
    required this.label,
    required this.account,
    required this.balance,
    required this.placeholder,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final Account? account;
  final double? balance;
  final String placeholder;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      label: '$label: ${account?.accountName ?? placeholder}',
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          side: BorderSide(color: scheme.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                CategoryBadge(
                  iconData: account?.accountType.icon ?? icon,
                  colorHex: account?.color,
                  size: 34,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account?.accountName ?? placeholder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: account == null
                              ? scheme.onSurfaceVariant
                              : scheme.onSurface,
                        ),
                      ),
                      if (account != null) ...[
                        const SizedBox(height: 1),
                        Text(
                          '${account!.accountType.label} · '
                          '${Formatters.money(balance ?? 0, currency: account!.currencyCode)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.expand_more_rounded, color: scheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyCategoriesCard extends StatelessWidget {
  const _EmptyCategoriesCard({
    required this.isTransfer,
    required this.type,
    required this.enabled,
    required this.onCreate,
  });

  final bool isTransfer;
  final TransactionType type;
  final bool enabled;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(Icons.category_outlined, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No ${isTransfer ? 'transfer' : type.label.toLowerCase()} '
                  'categories yet',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Create one to finish this transaction.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            key: const Key('create-category-button'),
            onPressed: enabled ? onCreate : null,
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('New'),
          ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final Category category;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: category.categoryName,
      child: Material(
        color: selected
            ? scheme.primary.withValues(alpha: 0.08)
            : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CategoryBadge(
                  icon: category.icon,
                  colorHex: category.color,
                  size: 34,
                ),
                const SizedBox(height: 6),
                Text(
                  category.categoryName,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AllCategoriesTile extends StatelessWidget {
  const _AllCategoriesTile({super.key, required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      label: 'All categories',
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.grid_view_rounded,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'All',
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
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
