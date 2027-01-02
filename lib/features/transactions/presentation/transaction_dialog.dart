import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/device_locale.dart';
import '../../../app/providers.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/decimal_input.dart';
import '../../../core/money/money_format.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../../core/widgets/date_field.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/profile_money.dart';
import '../domain/financial_transaction.dart';
import '../domain/transaction_filter.dart';
import 'category_grid.dart';
import 'transaction_type_switch.dart';
import '../../profiles/domain/category.dart';

class TransactionDialog extends ConsumerStatefulWidget {
  const TransactionDialog({
    required this.profile,
    required this.categories,
    this.existing,
    this.initialDate,
    this.recentCategoryIds = const {},
    super.key,
  });

  final LocalProfile profile;
  final List<TransactionCategory> categories;
  final FinancialTransaction? existing;

  /// The date of a new entry; today when null.
  final DateTime? initialDate;

  /// Preselected category per type for a new entry.
  final Map<TransactionType, String> recentCategoryIds;

  @override
  ConsumerState<TransactionDialog> createState() => _TransactionDialogState();
}

class _TransactionDialogState extends ConsumerState<TransactionDialog> {
  /// The entry being edited; null when adding, also after Duplicate.
  late FinancialTransaction? _existing = widget.existing;
  late final _notes = TextEditingController(text: widget.existing?.notes);
  late final _decimalSeparator = inputDecimalSeparator(deviceLocale(context));
  late final _amountFormatter = AmountInputFormatter(
    widget.profile.currencyScale,
    decimalSeparator: _decimalSeparator,
  );
  late final _amount = TextEditingController(
    text: widget.existing == null
        ? ''
        : formatScaledDecimal(
            widget.existing!.amountMinor,
            widget.profile.currencyScale,
            decimalSeparator: _decimalSeparator,
          ),
  );
  late TransactionType _type =
      widget.existing?.type ??
      (widget.categories.any(
            (category) =>
                !category.isArchived &&
                !category.isSystem &&
                category.type == TransactionType.expense,
          )
          ? TransactionType.expense
          : widget.categories
                .firstWhere(
                  (category) => !category.isArchived && !category.isSystem,
                )
                .type);
  List<TransactionCategory> get _selectableCategories => [
    for (final category in widget.categories)
      if ((!category.isArchived && !category.isSystem) ||
          category.id == _existing?.categoryId)
        category,
  ];
  Iterable<TransactionCategory> _activeCategories(TransactionType type) =>
      _selectableCategories.where(
        (category) => category.type == type && !category.isArchived,
      );
  String _defaultCategoryId(TransactionType type) {
    final active = _activeCategories(type);
    final recent = _existing == null ? widget.recentCategoryIds[type] : null;
    return (active.where((category) => category.id == recent).firstOrNull ??
            active.first)
        .id;
  }

  late String _categoryId =
      widget.existing?.categoryId ?? _defaultCategoryId(_type);
  late DateTime _date =
      widget.existing?.occurredAt.toLocal() ??
      widget.initialDate ??
      DateTime.now();
  late bool _paidFromSavings = widget.existing?.paidFromSavings ?? false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _notes.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final value = FinancialTransaction(
        id: _existing?.id ?? ref.read(idGeneratorProvider).generate(),
        profileId: widget.profile.id,
        notes: _notes.text,
        amountMinor: parseScaledDecimal(
          _amount.text,
          widget.profile.currencyScale,
        ),
        type: _type,
        categoryId: _categoryId,
        occurredAt: _date,
        paidFromSavings: _paidFromSavings,
      );
      await ref.read(transactionRepositoryProvider).save(value);
      final note = await _overLimitNote(value);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      if (note != null) {
        messenger.showSnackBar(SnackBar(content: Text(note)));
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = context.l10n.saveTransactionFailed(
            errorMessage(context.l10n, error),
          );
        });
      }
    }
  }

  /// The note for an expense that leaves its category over its monthly limit.
  Future<String?> _overLimitNote(FinancialTransaction saved) async {
    final category = widget.categories
        .where((category) => category.id == saved.categoryId)
        .firstOrNull;
    final limit = category?.monthlyLimitMinor;
    if (saved.type != TransactionType.expense ||
        saved.paidFromSavings ||
        limit == null) {
      return null;
    }
    try {
      final totals = await ref
          .read(transactionRepositoryProvider)
          .watchTotals(
            saved.profileId,
            TransactionFilter.month(saved.occurredAt.toLocal())
                .withCategories({saved.categoryId}),
          )
          .first;
      final over =
          totals.expense - totals.expenseFromSavings - BigInt.from(limit);
      if (over <= BigInt.zero || !mounted) return null;
      final amount = formatProfileTotal(context, widget.profile, over);
      return context.l10n.overLimit(category!.name, amount);
    } on Object {
      // The entry is saved; a failed lookup only skips the note.
      return null;
    }
  }

  /// Turns the edit form into an unsaved copy dated today.
  void _duplicate() => setState(() {
    final archived = !_activeCategories(_type)
        .any((category) => category.id == _categoryId);
    _existing = null;
    _date = DateTime.now();
    _error = null;
    if (archived) _categoryId = _activeCategories(_type).first.id;
  });

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (selected != null && mounted) {
      setState(
        () => _date = DateTime(
          selected.year,
          selected.month,
          selected.day,
          _date.hour,
          _date.minute,
        ),
      );
    }
  }

  Widget _paidFromSavingsSwitch() {
    final left = ref.watch(savingsLeftProvider(widget.profile.id)).value;
    return SwitchListTile(
      key: const Key('paid-from-savings'),
      contentPadding: EdgeInsets.zero,
      title: Text(context.l10n.paidFromSavings),
      subtitle: left == null
          ? null
          : Text(
              context.l10n.savingsLeft(
                formatProfileTotal(context, widget.profile, left),
              ),
            ),
      value: _paidFromSavings,
      onChanged: _saving
          ? null
          : (value) => setState(() => _paidFromSavings = value),
    );
  }

  @override
  Widget build(BuildContext context) => AdaptiveForm(
    saving: _saving,
    dialogWidth: 440,
    fullHeight: true,
    title: _existing == null
        ? context.l10n.addTransaction
        : context.l10n.editTransaction,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        TransactionTypeSwitch(
          types: [
            for (final type in TransactionType.values)
              if (_activeCategories(type).isNotEmpty || type == _type) type,
          ],
          selected: _type,
          onChanged: _saving
              ? null
              : (type) => setState(() {
                  _type = type;
                  _paidFromSavings = false;
                  _categoryId = _defaultCategoryId(_type);
                }),
        ),
        TextField(
          controller: _amount,
          inputFormatters: [_amountFormatter],
          enabled: !_saving,
          keyboardType: TextInputType.numberWithOptions(
            decimal: widget.profile.currencyScale > 0,
          ),
          decoration: InputDecoration(
            labelText: context.l10n.amountIn(widget.profile.currencyCode),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            Text(
              context.l10n.category,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            CategoryGrid(
              // A new type opens its window at its own selection.
              key: ValueKey(_type),
              categories: [
                for (final category in _selectableCategories)
                  if (category.type == _type) category,
              ],
              selectedId: _categoryId,
              onSelected: _saving
                  ? null
                  : (id) => setState(() => _categoryId = id),
            ),
          ],
        ),
        if (_type == TransactionType.expense) _paidFromSavingsSwitch(),
        DateField(
          label: context.l10n.date,
          value: _date,
          onTap: _saving ? null : _pickDate,
        ),
        TextField(
          controller: _notes,
          enabled: !_saving,
          minLines: 1,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: context.l10n.notesOptional,
            hintText: context.l10n.transactionNotesHint,
          ),
        ),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: Text(context.l10n.cancel),
      ),
      if (_existing != null)
        TextButton(
          onPressed: _saving || _activeCategories(_type).isEmpty
              ? null
              : _duplicate,
          child: Text(context.l10n.duplicate),
        ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: Text(_saving ? context.l10n.saving : context.l10n.save),
      ),
    ],
  );
}
