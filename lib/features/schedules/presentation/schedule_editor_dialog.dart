import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/dates/calendar_date.dart';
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
      setState(() => _intervalError = 'Enter a whole number from 1 to 999.');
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
      if (_categoryId == null) throw StateError('Choose an active category.');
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
          _error = 'Could not save schedule: ${errorMessage(error)}';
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
    final entries = count == 1 ? '1 entry' : '$count entries';
    final amount = formatProfileMoney(
      context,
      widget.profile,
      schedule.amountMinor,
    );
    final first = DateFormat.yMMMd().format(schedule.nextDate!);
    final hint = widget.existing == null
        ? 'To post fewer, go back and choose a later first date.'
        : 'To confirm them one by one, go back and turn off automatic posting.';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Post past entries?'),
        content: Text(
          'Saving posts $entries of $amount now, starting from $first. $hint',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Go back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save and post'),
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
    title: widget.existing == null ? 'New schedule' : 'Edit schedule',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _name,
          enabled: !_saving,
          inputFormatters: [nameLengthFormatter],
          decoration: const InputDecoration(
            labelText: 'Schedule name',
            hintText: 'Salary, rent, subscription...',
          ),
        ),
        AppDropdown<TransactionType>(
          value: _type,
          decoration: const InputDecoration(labelText: 'Type'),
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
                  label: type.label,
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
          decoration: const InputDecoration(labelText: 'Category'),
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
            labelText: 'Amount (${widget.profile.currencyCode})',
            helperText: widget.profile.currencyScale == 0
                ? 'Whole numbers only.'
                : 'Up to ${widget.profile.currencyScale} decimal places.',
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Automatic posting'),
          subtitle: const Text(
            'Off: confirm each due entry. On: post when the app opens or resumes, or at midnight while it is open.',
          ),
          value: _automatic,
          onChanged: _saving
              ? null
              : (value) => setState(() => _automatic = value),
        ),
        AppDropdown<RepeatUnit>(
          value: _unit,
          decoration: const InputDecoration(labelText: 'Repeat'),
          options: [
            for (final unit in RepeatUnit.values)
              DropdownOption(
                value: unit,
                label: switch (unit) {
                  RepeatUnit.once => 'One-time',
                  RepeatUnit.day => 'Daily',
                  RepeatUnit.week => 'Weekly',
                  RepeatUnit.month => 'Monthly',
                  RepeatUnit.year => 'Yearly',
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
              labelText: 'Every N ${_unit.name}s',
              helperText: '1 to 999',
              errorText: _intervalError,
              errorMaxLines: 3,
            ),
          ),
        DateField(
          label: 'First date',
          value: _start,
          onTap: _saving || widget.existing != null ? null : () => _date(false),
        ),
        if (widget.existing != null)
          const Text(
            'First date and recurrence are fixed. Changes affect only unposted entries. Cancel and create a new schedule to change recurrence.',
          ),
        DateField(
          label: 'End date (optional)',
          value: _end,
          onTap: _saving ? null : () => _date(true),
          onClear: () => setState(() => _end = null),
        ),
        TextField(
          controller: _notes,
          enabled: !_saving,
          decoration: const InputDecoration(labelText: 'Notes (optional)'),
        ),
        const Text(
          'Automatic entries post this exact amount for every missed date. You can change the amount when confirming an entry yourself. Resuming a paused schedule asks whether to skip missed dates.',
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
        child: Text(_saving ? 'Saving...' : 'Save schedule'),
      ),
    ],
  );
}
