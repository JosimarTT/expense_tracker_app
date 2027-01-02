import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/dates/calendar_date.dart';
import '../../../core/errors/user_error.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/device_locale.dart';
import '../../../app/providers.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/decimal_input.dart';
import '../../../core/money/latin_digits.dart';
import '../../../core/money/money_format.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/name_length_formatter.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/category_avatar.dart';
import '../../profiles/presentation/profile_money.dart';
import '../../transactions/domain/financial_transaction.dart';
import '../../transactions/presentation/transaction_type_icon.dart';
import '../../transactions/presentation/transaction_type_label.dart';
import '../domain/transaction_schedule.dart';
import '../../profiles/domain/category.dart';

class ScheduleEditorDialog extends ConsumerStatefulWidget {
  const ScheduleEditorDialog({
    required this.profile,
    required this.categories,
    this.existing,
    super.key,
  });
  final LocalProfile profile;
  final List<TransactionCategory> categories;
  final TransactionSchedule? existing;

  @override
  ConsumerState<ScheduleEditorDialog> createState() =>
      _ScheduleEditorDialogState();
}

class _ScheduleEditorDialogState extends ConsumerState<ScheduleEditorDialog> {
  late final _name = TextEditingController(text: widget.existing?.name);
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
  late final _interval = TextEditingController(
    text: '${widget.existing?.interval ?? 1}',
  );
  late TransactionType _type =
      widget.existing?.type ??
      widget.categories
          .firstWhere((category) => !category.isArchived && !category.isSystem)
          .type;
  late String? _categoryId =
      widget.existing?.categoryId ??
      widget.categories
          .where(
            (category) =>
                !category.isArchived &&
                !category.isSystem &&
                category.type == _type,
          )
          .firstOrNull
          ?.id;
  late DateTime _start =
      widget.existing?.startDate ?? calendarDate(DateTime.now());
  late DateTime? _end = widget.existing?.endDate;
  late RepeatUnit _unit = widget.existing?.repeatUnit ?? RepeatUnit.month;
  late bool _automatic = widget.existing?.automatic ?? false;
  final _intervalKey = GlobalKey();
  bool _saving = false;
  String? _error;
  String? _intervalError;

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    _amount.dispose();
    _interval.dispose();
    super.dispose();
  }

  Future<void> _date(bool end) async {
    final date = await showDatePicker(
      context: context,
      initialDate: end ? (_end ?? _start) : _start,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
    );
    if (date != null && mounted) {
      setState(() {
        if (end) {
          _end = calendarDate(date);
        } else {
          _start = calendarDate(date);
        }
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final interval = _unit == RepeatUnit.once
        ? 1
        : int.tryParse(_interval.text.trim());
    if (interval == null || interval < 1 || interval > 999) {
      setState(() => _intervalError = context.l10n.intervalRange);
      await WidgetsBinding.instance.endOfFrame;
      final field = _intervalKey.currentContext;
      if (field != null && field.mounted) {
        await Scrollable.ensureVisible(field);
      }
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
      _intervalError = null;
    });
    try {
      if (_categoryId == null) {
        throw const ProblemError(Problem.chooseCategory);
      }
      final schedule = TransactionSchedule(
        id: widget.existing?.id ?? ref.read(idGeneratorProvider).generate(),
        profileId: widget.profile.id,
        name: _name.text,
        notes: _notes.text,
        amountMinor: parseScaledDecimal(
          _amount.text,
          widget.profile.currencyScale,
        ),
        type: _type,
        categoryId: _categoryId!,
        startDate: _start,
        endDate: _end,
        repeatUnit: _unit,
        interval: interval,
        automatic: _automatic,
        // Saving keeps the stored values; these only count unposted entries.
        nextIndex: widget.existing?.nextIndex ?? 0,
        paused: widget.existing?.paused ?? false,
      );
      if (!await _confirmPastEntries(schedule)) {
        if (mounted) setState(() => _saving = false);
        return;
      }
      if (!mounted) return;
      await ref.read(scheduleRepositoryProvider).save(schedule);
      if (mounted) Navigator.pop(context, true);
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = context.l10n.saveScheduleFailed(
            errorMessage(context.l10n, error),
          );
        });
      }
    }
  }

  /// Saving an automatic schedule posts every unposted date right away, so ask
  /// first when some are in the past.
  Future<bool> _confirmPastEntries(TransactionSchedule schedule) async {
    final now = DateTime.now();
    if (!schedule.automatic ||
        schedule.paused ||
        schedule.missedBefore(now) == 0) {
      return true;
    }
    final count = schedule.dueCount(now);
    final amount = formatProfileMoney(
      context,
      widget.profile,
      schedule.amountMinor,
    );
    final first = DateFormat.yMMMd().format(schedule.nextDate!);
    final l10n = context.l10n;
    final hint = widget.existing == null ? l10n.hintFewer : l10n.hintOneByOne;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.postPastTitle),
        content: Text('${l10n.postPastMessage(count, amount, first)} $hint'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.goBack),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.saveAndPost),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) => AdaptiveForm(
    saving: _saving,
    dialogWidth: 440,
    title: widget.existing == null
        ? context.l10n.newSchedule
        : context.l10n.editSchedule,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _name,
          enabled: !_saving,
          inputFormatters: [nameLengthFormatter],
          decoration: InputDecoration(
            labelText: context.l10n.scheduleName,
            hintText: context.l10n.scheduleNameHint,
          ),
        ),
        AppDropdown<TransactionType>(
          value: _type,
          decoration: InputDecoration(labelText: context.l10n.type),
          options: [
            for (final type in TransactionType.values)
              if (type == _type ||
                  widget.categories.any(
                    (category) =>
                        !category.isArchived &&
                        !category.isSystem &&
                        category.type == type,
                  ))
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
                  _categoryId = widget.categories
                      .where(
                        (category) =>
                            !category.isArchived &&
                            !category.isSystem &&
                            category.type == _type,
                      )
                      .firstOrNull
                      ?.id;
                }),
        ),
        AppDropdown<String>(
          key: ValueKey(_type),
          value:
              widget.categories.any(
                (category) =>
                    !category.isArchived &&
                    !category.isSystem &&
                    category.id == _categoryId,
              )
              ? _categoryId
              : null,
          decoration: InputDecoration(labelText: context.l10n.category),
          options: [
            for (final category in widget.categories)
              if (!category.isArchived &&
                  !category.isSystem &&
                  category.type == _type)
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
              : (value) => setState(() => _categoryId = value),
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
            helperText: widget.profile.currencyScale == 0
                ? context.l10n.wholeNumbers
                : context.l10n.decimalHint(widget.profile.currencyScale),
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.l10n.automaticPosting),
          subtitle: Text(context.l10n.automaticPostingHint),
          value: _automatic,
          onChanged: _saving
              ? null
              : (value) => setState(() => _automatic = value),
        ),
        AppDropdown<RepeatUnit>(
          value: _unit,
          decoration: InputDecoration(labelText: context.l10n.repeat),
          options: [
            for (final unit in RepeatUnit.values)
              DropdownOption(
                value: unit,
                label: switch (unit) {
                  RepeatUnit.once => context.l10n.oneTime,
                  RepeatUnit.day => context.l10n.daily,
                  RepeatUnit.week => context.l10n.weekly,
                  RepeatUnit.month => context.l10n.monthly,
                  RepeatUnit.year => context.l10n.yearly,
                },
              ),
          ],
          onChanged: _saving || widget.existing != null
              ? null
              : (value) => setState(() => _unit = value!),
        ),
        if (_unit != RepeatUnit.once)
          TextField(
            key: _intervalKey,
            controller: _interval,
            enabled: !_saving && widget.existing == null,
            onChanged: (_) => setState(() => _intervalError = null),
            inputFormatters: const [LatinDigitsFormatter()],
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: context.l10n.everyN(_unit.name),
              helperText: context.l10n.intervalBounds,
              errorText: _intervalError,
              errorMaxLines: 3,
            ),
          ),
        DateField(
          label: context.l10n.firstDate,
          value: _start,
          onTap: _saving || widget.existing != null ? null : () => _date(false),
        ),
        if (widget.existing != null) Text(context.l10n.datesFixed),
        DateField(
          label: context.l10n.endDate,
          value: _end,
          onTap: _saving ? null : () => _date(true),
          onClear: () => setState(() => _end = null),
        ),
        TextField(
          controller: _notes,
          enabled: !_saving,
          decoration: InputDecoration(labelText: context.l10n.notesOptional),
        ),
        Text(context.l10n.automaticNote),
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
      FilledButton(
        onPressed: _saving ? null : _save,
        child: Text(_saving ? context.l10n.saving : context.l10n.saveSchedule),
      ),
    ],
  );
}
