import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/dates/calendar_date.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/errors/user_error.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/decimal_input.dart';
import '../../../core/money/money_format.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/device_locale.dart';
import '../../../core/widgets/name_length_formatter.dart';
import '../../transactions/domain/financial_transaction.dart';
import '../../transactions/presentation/transaction_type_icon.dart';
import '../../transactions/presentation/transaction_type_label.dart';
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
  late final _goalFormatter = AmountInputFormatter(
    widget.profile.currencyScale,
    decimalSeparator: _decimalSeparator,
  );
  late final _limitFormatter = AmountInputFormatter(
    widget.profile.currencyScale,
    decimalSeparator: _decimalSeparator,
  );
  late final _limit = _amountController(widget.category?.monthlyLimitMinor);
  late final _goal = _amountController(widget.category?.goalMinor);
  late DateTime? _goalDate = widget.category?.goalDate;
  final _nameKey = GlobalKey();
  final _limitKey = GlobalKey();
  final _goalKey = GlobalKey();
  final _errorKey = GlobalKey();
  final _iconScroll = ScrollController();
  bool _saving = false;
  String? _error;
  String? _nameError;
  String? _limitError;
  String? _goalError;

  @override
  void dispose() {
    _name.dispose();
    _limit.dispose();
    _goal.dispose();
    _iconScroll.dispose();
    super.dispose();
  }

  TextEditingController _amountController(int? minor) => TextEditingController(
    text: minor == null
        ? ''
        : formatScaledDecimal(
            minor,
            widget.profile.currencyScale,
            decimalSeparator: _decimalSeparator,
          ),
  );

  /// The amount in an optional field, or null when empty. Throws a
  /// [FormatException] unless it is above zero.
  int? _optionalAmount(TextEditingController field) {
    if (field.text.trim().isEmpty) return null;
    final amount = parseScaledDecimal(field.text, widget.profile.currencyScale);
    if (amount == 0) {
      throw const ProblemError(Problem.amountAboveZeroOrEmpty);
    }
    return amount;
  }

  Future<void> _reveal(GlobalKey key) async {
    await WidgetsBinding.instance.endOfFrame;
    final field = key.currentContext;
    if (field != null && field.mounted) {
      await Scrollable.ensureVisible(field);
    }
  }

  Future<void> _showNameError(String message) {
    setState(() {
      _saving = false;
      _nameError = message;
    });
    return _reveal(_nameKey);
  }

  Future<void> _showLimitError(String message) {
    setState(() => _limitError = message);
    return _reveal(_limitKey);
  }

  Future<void> _showGoalError(String message) {
    setState(() => _goalError = message);
    return _reveal(_goalKey);
  }

  Future<void> _pickGoalDate() async {
    final today = DateUtils.dateOnly(clock.now());
    final date = _goalDate;
    var initial = date == null
        ? today
        : DateTime(date.year, date.month, date.day);
    if (initial.isBefore(today)) initial = today;
    final selected = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: DateTime(2200, 12, 31),
    );
    if (selected != null && mounted) {
      setState(() {
        _goalDate = calendarDate(selected);
        _goalError = null;
      });
    }
  }

  /// Why [name] cannot be used, or null. Names are unique within a type, in
  /// this form only. A category keeping its name and type is not checked, so
  /// existing duplicates stay editable.
  Future<String?> _takenNameError(String name) async {
    final wanted = name.toLowerCase();
    final existing = widget.category;
    if (existing != null &&
        existing.type == _type &&
        existing.name.trim().toLowerCase() == wanted) {
      return null;
    }
    final l10n = context.l10n;
    final categories = await ref
        .read(categoryRepositoryProvider)
        .watchCategories(widget.profile.id)
        .first;
    final matches = categories.where(
      (category) =>
          category.id != existing?.id &&
          category.type == _type &&
          category.name.trim().toLowerCase() == wanted,
    );
    if (matches.isEmpty) return null;
    return matches.every((category) => category.isArchived)
        ? l10n.archivedNameTaken
        : l10n.categoryNameTaken;
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _name.text.trim();
    if (name.isEmpty) return _showNameError(context.l10n.enterCategoryName);
    int? limit;
    if (_type == TransactionType.expense) {
      try {
        limit = _optionalAmount(_limit);
      } on UserError catch (error) {
        return _showLimitError(errorMessage(context.l10n, error));
      }
    }
    int? goal;
    DateTime? goalDate;
    if (_type == TransactionType.savings) {
      try {
        goal = _optionalAmount(_goal);
      } on UserError catch (error) {
        return _showGoalError(errorMessage(context.l10n, error));
      }
      goalDate = _goalDate;
      if (goalDate != null && goal == null) {
        return _showGoalError(context.l10n.enterGoalOrClear);
      }
    }
    setState(() {
      _saving = true;
      _error = null;
      _nameError = null;
      _limitError = null;
      _goalError = null;
    });
    try {
      final nameError = await _takenNameError(name);
      if (!mounted) return;
      if (nameError != null) return await _showNameError(nameError);
      await ref
          .read(categoryRepositoryProvider)
          .save(
            widget.profile.id,
            TransactionCategory(
              id:
                  widget.category?.id ??
                  ref.read(idGeneratorProvider).generate(),
              name: name,
              type: _type,
              iconKey: _icon,
              colorArgb: _color,
              defaultBudgetBucket: _type == TransactionType.expense
                  ? _budgetBucket
                  : null,
              monthlyLimitMinor: limit,
              goalMinor: goal,
              goalDate: goalDate,
            ),
          );
      if (mounted) Navigator.pop(context);
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = context.l10n.saveCategoryFailed(
            errorMessage(context.l10n, error),
          );
        });
        await _reveal(_errorKey);
      }
    }
  }

  Widget _iconOption(String key) => IconButton(
    key: ValueKey('category-icon-$key'),
    tooltip: context.l10n.iconName(key),
    isSelected: _icon == key,
    onPressed: _saving ? null : () => setState(() => _icon = key),
    style: IconButton.styleFrom(
      padding: const EdgeInsets.all(4),
      backgroundColor: _icon == key
          ? Theme.of(context).colorScheme.secondaryContainer
          : null,
    ),
    icon: CategoryAvatar(iconKey: key, colorArgb: _color),
  );

  /// The icons in their own scrolling window, so the fields stay in view.
  Widget _iconWindow() {
    final theme = Theme.of(context);
    final side =
        theme.inputDecorationTheme.enabledBorder?.borderSide ??
        BorderSide(color: theme.colorScheme.outlineVariant);
    final radius = BorderRadius.circular(20);
    return DecoratedBox(
      key: const Key('category-icons'),
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border.fromBorderSide(side),
        borderRadius: radius,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Scrollbar(
          controller: _iconScroll,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _iconScroll,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (index, MapEntry(key: group, value: keys))
                    in CategoryOptions.iconGroups.entries.indexed) ...[
                  if (index > 0) const SizedBox(height: 8),
                  Text(
                    context.l10n.iconGroup(group),
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    children: [for (final key in keys) _iconOption(key)],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AdaptiveForm(
    saving: _saving,
    dialogWidth: 420,
    title: widget.category == null
        ? context.l10n.newCategory
        : context.l10n.editCategory,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.category != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(context.l10n.categoryHistoryNote),
          ),
        TextField(
          key: _nameKey,
          controller: _name,
          enabled: !_saving,
          inputFormatters: [nameLengthFormatter],
          onChanged: (_) => setState(() => _nameError = null),
          decoration: InputDecoration(
            labelText: context.l10n.categoryName,
            errorText: _nameError,
            errorMaxLines: 3,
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
          decoration: InputDecoration(labelText: context.l10n.transactionType),
          options: [
            for (final type in TransactionType.values)
              DropdownOption(
                value: type,
                label: type.label(context.l10n),
                leading: TransactionTypeIcon(type: type),
              ),
          ],
          onChanged: _saving
              ? null
              : (value) => setState(() {
                  _type = value!;
                  _nameError = null;
                }),
        ),
        if (_type == TransactionType.savings) ...[
          const SizedBox(height: 12),
          TextField(
            key: _goalKey,
            controller: _goal,
            enabled: !_saving,
            onChanged: (_) => setState(() => _goalError = null),
            inputFormatters: [_goalFormatter],
            keyboardType: TextInputType.numberWithOptions(
              decimal: widget.profile.currencyScale > 0,
            ),
            decoration: InputDecoration(
              labelText: context.l10n.savingsGoalIn(
                widget.profile.currencyCode,
              ),
              errorText: _goalError,
              errorMaxLines: 3,
            ),
          ),
          const SizedBox(height: 12),
          DateField(
            label: context.l10n.targetDate,
            value: _goalDate,
            onTap: _saving ? null : _pickGoalDate,
            onClear: () => setState(() {
              _goalDate = null;
              _goalError = null;
            }),
          ),
        ],
        if (_type == TransactionType.expense) ...[
          const SizedBox(height: 12),
          AppDropdown<String>(
            key: const Key('category-budget-bucket'),
            value: _budgetBucket,
            decoration: InputDecoration(labelText: context.l10n.budgetClass),
            options: [
              DropdownOption(value: 'needs', label: context.l10n.needs),
              DropdownOption(value: 'wants', label: context.l10n.wants),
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
            inputFormatters: [_limitFormatter],
            keyboardType: TextInputType.numberWithOptions(
              decimal: widget.profile.currencyScale > 0,
            ),
            decoration: InputDecoration(
              labelText: context.l10n.monthlyLimitIn(
                widget.profile.currencyCode,
              ),
              errorText: _limitError,
              errorMaxLines: 3,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text(context.l10n.color, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final color in CategoryOptions.colors)
              Semantics(
                label: context.l10n.colorValue(color.toRadixString(16)),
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
            key: _errorKey,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 16),
        Text(context.l10n.icon, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
      ],
    ),
    fill: _iconWindow(),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: Text(context.l10n.cancel),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: Text(_saving ? context.l10n.saving : context.l10n.saveCategory),
      ),
    ],
  );
}
