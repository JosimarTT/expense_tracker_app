import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/device_locale.dart';
import '../../../app/providers.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/decimal_input.dart';
import '../../../core/money/money_format.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/date_field.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/category_avatar.dart';
import '../domain/financial_transaction.dart';
import 'transaction_type_icon.dart';
import '../../profiles/domain/category.dart';

class TransactionDialog extends ConsumerStatefulWidget {
  const TransactionDialog({
    required this.profile,
    required this.categories,
    this.existing,
    super.key,
  });

  final LocalProfile profile;
  final List<TransactionCategory> categories;
  final FinancialTransaction? existing;

  @override
  ConsumerState<TransactionDialog> createState() => _TransactionDialogState();
}

class _TransactionDialogState extends ConsumerState<TransactionDialog> {
  late final _notes = TextEditingController(text: widget.existing?.notes);
  late final _decimalSeparator = inputDecimalSeparator(deviceLocale(context));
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
          category.id == widget.existing?.categoryId)
        category,
  ];
  late String _categoryId =
      widget.existing?.categoryId ??
      _selectableCategories.firstWhere((category) => category.type == _type).id;
  late DateTime _date = widget.existing?.occurredAt.toLocal() ?? DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _notes.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final value = FinancialTransaction(
        id: widget.existing?.id ?? ref.read(idGeneratorProvider).generate(),
        profileId: widget.profile.id,
        notes: _notes.text,
        amountMinor: parseScaledDecimal(
          _amount.text,
          widget.profile.currencyScale,
        ),
        type: _type,
        categoryId: _categoryId,
        occurredAt: _date,
      );
      await ref.read(transactionRepositoryProvider).save(value);
      if (mounted) Navigator.pop(context);
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save transaction: ${errorMessage(error)}';
        });
      }
    }
  }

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

  @override
  Widget build(BuildContext context) => AdaptiveForm(
    saving: _saving,
    title: widget.existing == null ? 'Add transaction' : 'Edit transaction',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        TextField(
          controller: _amount,
          inputFormatters: [
            AmountInputFormatter(
              widget.profile.currencyScale,
              decimalSeparator: _decimalSeparator,
            ),
          ],
          enabled: !_saving,
          keyboardType: TextInputType.numberWithOptions(
            decimal: widget.profile.currencyScale > 0,
          ),
          decoration: InputDecoration(
            labelText: 'Amount (${widget.profile.currencyCode})',
          ),
        ),
        AppDropdown<TransactionType>(
          value: _type,
          decoration: const InputDecoration(labelText: 'Type'),
          options: [
            for (final type in TransactionType.values)
              if (_selectableCategories.any(
                    (category) => category.type == type && !category.isArchived,
                  ) ||
                  type == _type)
                DropdownOption(
                  value: type,
                  label: type.label,
                  leading: TransactionTypeIcon(type: type),
                ),
          ],
          onChanged: _saving
              ? null
              : (value) => setState(() {
                  if (value == _type) return;
                  _type = value!;
                  _categoryId = _selectableCategories
                      .firstWhere(
                        (category) =>
                            category.type == _type && !category.isArchived,
                      )
                      .id;
                }),
        ),
        AppDropdown<String>(
          key: ValueKey(_type),
          value: _categoryId,
          decoration: const InputDecoration(labelText: 'Category'),
          options: [
            for (final category in _selectableCategories.where(
              (category) => category.type == _type,
            ))
              DropdownOption(
                value: category.id,
                label: category.name,
                leading: CategoryAvatar(
                  iconKey: category.iconKey,
                  colorArgb: category.colorArgb,
                  radius: 16,
                ),
              ),
          ],
          onChanged: _saving
              ? null
              : (value) => setState(() => _categoryId = value!),
        ),
        DateField(
          label: 'Date',
          value: _date,
          onTap: _saving ? null : _pickDate,
        ),
        TextField(
          controller: _notes,
          enabled: !_saving,
          minLines: 1,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Notes (optional)',
            hintText: 'Add details about this transaction',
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
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: Text(_saving ? 'Saving...' : 'Save'),
      ),
    ],
  );
}
