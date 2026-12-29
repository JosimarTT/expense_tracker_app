import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/decimal_input.dart';
import '../../../core/money/money_format.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/device_locale.dart';
import '../../transactions/domain/financial_transaction.dart';
import '../../transactions/presentation/transaction_type_icon.dart';
import '../domain/category_options.dart';
import '../domain/profile.dart';
import 'category_avatar.dart';
import '../domain/category.dart';

class CategoryEditorDialog extends ConsumerStatefulWidget {
  const CategoryEditorDialog({required this.profile, this.category, super.key});

  final LocalProfile profile;
  final TransactionCategory? category;

  @override
  ConsumerState<CategoryEditorDialog> createState() =>
      _CategoryEditorDialogState();
}

class _CategoryEditorDialogState extends ConsumerState<CategoryEditorDialog> {
  late final _name = TextEditingController(text: widget.category?.name);
  late TransactionType _type = widget.category?.type ?? TransactionType.expense;
  late String _budgetBucket = widget.category?.defaultBudgetBucket ?? 'needs';
  late String _icon = widget.category?.iconKey ?? 'category';
  late int _color = widget.category?.colorArgb ?? CategoryOptions.colors.first;
  late final _decimalSeparator = inputDecimalSeparator(deviceLocale(context));
  late final _limit = TextEditingController(
    text: switch (widget.category?.monthlyLimitMinor) {
      final limit? => formatScaledDecimal(
        limit,
        widget.profile.currencyScale,
        decimalSeparator: _decimalSeparator,
      ),
      null => '',
    },
  );
  final _limitKey = GlobalKey();
  bool _saving = false;
  String? _error;
  String? _limitError;

  @override
  void dispose() {
    _name.dispose();
    _limit.dispose();
    super.dispose();
  }

  Future<void> _showLimitError(String message) async {
    setState(() => _limitError = message);
    await WidgetsBinding.instance.endOfFrame;
    final field = _limitKey.currentContext;
    if (field != null && field.mounted) {
      await Scrollable.ensureVisible(field);
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Enter a category name.');
      return;
    }
    int? limit;
    if (_type == TransactionType.expense && _limit.text.trim().isNotEmpty) {
      try {
        limit = parseScaledDecimal(_limit.text, widget.profile.currencyScale);
      } on FormatException catch (error) {
        return _showLimitError(error.message);
      }
      if (limit == 0) {
        return _showLimitError('Enter an amount above zero, or leave empty.');
      }
    }
    setState(() {
      _saving = true;
      _error = null;
      _limitError = null;
    });
    try {
      await ref
          .read(categoryRepositoryProvider)
          .save(
            widget.profile.id,
            TransactionCategory(
              id:
                  widget.category?.id ??
                  ref.read(idGeneratorProvider).generate(),
              name: _name.text.trim(),
              type: _type,
              iconKey: _icon,
              colorArgb: _color,
              defaultBudgetBucket: _type == TransactionType.expense
                  ? _budgetBucket
                  : null,
              monthlyLimitMinor: limit,
            ),
          );
      if (mounted) Navigator.pop(context);
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save category: ${errorMessage(error)}';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AdaptiveForm(
    saving: _saving,
    dialogWidth: 420,
    title: widget.category == null ? 'New category' : 'Edit category',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.category != null)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
              'Name, icon, and color changes also update how historical transactions appear. '
              'A category with history cannot change transaction type.',
            ),
          ),
        TextField(
          controller: _name,
          enabled: !_saving,
          decoration: InputDecoration(
            labelText: 'Category name',
            // Shows the chosen icon and color, like the type field's icon.
            prefixIcon: Padding(
              padding: const EdgeInsets.all(8),
              child: CategoryAvatar(
                iconKey: _icon,
                colorArgb: _color,
                radius: 16,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        AppDropdown<TransactionType>(
          value: _type,
          decoration: const InputDecoration(labelText: 'Transaction type'),
          options: [
            for (final type in TransactionType.values)
              DropdownOption(
                value: type,
                label: type.label,
                leading: TransactionTypeIcon(type: type),
              ),
          ],
          onChanged: _saving ? null : (value) => setState(() => _type = value!),
        ),
        if (_type == TransactionType.expense) ...[
          const SizedBox(height: 12),
          AppDropdown<String>(
            key: const Key('category-budget-bucket'),
            value: _budgetBucket,
            decoration: const InputDecoration(
              labelText: 'Budget classification',
            ),
            options: const [
              DropdownOption(value: 'needs', label: 'Needs'),
              DropdownOption(value: 'wants', label: 'Wants'),
            ],
            onChanged: _saving
                ? null
                : (value) => setState(() => _budgetBucket = value!),
          ),
          const SizedBox(height: 12),
          TextField(
            key: _limitKey,
            controller: _limit,
            enabled: !_saving,
            inputFormatters: [
              AmountInputFormatter(
                widget.profile.currencyScale,
                decimalSeparator: _decimalSeparator,
              ),
            ],
            keyboardType: TextInputType.numberWithOptions(
              decimal: widget.profile.currencyScale > 0,
            ),
            decoration: InputDecoration(
              labelText: 'Monthly limit (${widget.profile.currencyCode})',
              errorText: _limitError,
              errorMaxLines: 3,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text('Icon', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 4,
          children: [
            for (final key in CategoryOptions.iconKeys)
              IconButton(
                key: ValueKey('category-icon-$key'),
                tooltip: key.replaceAll('_', ' '),
                onPressed: _saving ? null : () => setState(() => _icon = key),
                style: IconButton.styleFrom(
                  backgroundColor: _icon == key
                      ? Theme.of(context).colorScheme.secondaryContainer
                      : null,
                ),
                icon: CategoryAvatar(
                  iconKey: key,
                  colorArgb: _color,
                  radius: 16,
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Color', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final color in CategoryOptions.colors)
              Semantics(
                label: 'Color ${color.toRadixString(16)}',
                selected: color == _color,
                child: InkWell(
                  key: ValueKey('category-color-$color'),
                  onTap: _saving ? null : () => setState(() => _color = color),
                  customBorder: const CircleBorder(),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: Color(color),
                    child: color == _color
                        ? const Icon(Icons.check, color: AppColors.textHeadline)
                        : null,
                  ),
                ),
              ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 16),
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: Text(_saving ? 'Saving...' : 'Save category'),
      ),
    ],
  );
}
