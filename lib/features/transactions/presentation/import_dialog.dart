import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/error_message.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../domain/transaction_import.dart';

/// The user's choice for an import, with the counts it was made on.
typedef ImportChoice = ({
  ImportMode mode,
  bool dayFirst,
  ImportPreview preview,
});

/// Shows what a file would change and how to import it. Pops with the choice.
class ImportDialog extends StatefulWidget {
  const ImportDialog({
    required this.profileName,
    required this.preview,
    required this.dayFirst,
    required this.reload,
    super.key,
  });

  final String profileName;
  final ImportPreview preview;

  /// The order [preview] was read with.
  final bool dayFirst;

  /// Reads the file again with another day and month order.
  final Future<ImportPreview> Function(bool dayFirst) reload;

  @override
  State<ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<ImportDialog> {
  late var _preview = widget.preview;
  late var _dayFirst = widget.dayFirst;
  var _mode = ImportMode.add;
  bool _loading = false;
  Object? _error;

  Future<void> _setDayFirst(bool dayFirst) async {
    setState(() {
      _dayFirst = dayFirst;
      _loading = true;
      _error = null;
    });
    try {
      final preview = await widget.reload(dayFirst);
      if (mounted) setState(() => _preview = preview);
    } on Object catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _count(int count, String noun) =>
      '$count $noun${count == 1 ? '' : 's'}';

  String get _addEffect {
    final added = '${_preview.add.added} new.';
    return switch (_preview.onDevice) {
      0 => added,
      1 => '$added The one already on this device stays as it is.',
      final count =>
        '$added The $count already on this device stay as they are.',
    };
  }

  String get _replaceEffect {
    final replace = _preview.replace;
    return 'Match the file: ${replace.added} added, ${replace.changed} '
        'changed, ${replace.deleted} deleted. Budgets and schedules stay.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = _preview.changes(_mode).newCategories;
    final ambiguous = _preview.ambiguousDate;
    final date = DateFormat.yMMMd();
    Widget radio(ImportMode mode, String title, String effect) => RadioListTile(
      key: Key('import-${mode.name}'),
      contentPadding: EdgeInsets.zero,
      value: mode,
      title: Text(title),
      subtitle: Text(effect),
    );
    final notes = [
      if (categories.isNotEmpty)
        'New categories: ${categories.join(', ')}. New expense categories '
            'count as Wants.',
      if (_preview.withoutId case final count when count > 0)
        '${_count(count, 'row')} without an ID will be added as new, again on '
            'every Add.',
      if (_preview.unusedMoney case final count when count > 0)
        '${_count(count, '"Unused money" row')} skipped: the app calculates '
            'them.',
    ];
    final error = _error;
    return AdaptiveForm(
      saving: false,
      dialogWidth: 400,
      title: 'Import transactions',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${_count(_preview.transactions, 'transaction')} for '
            '"${widget.profileName}".',
          ),
          if (ambiguous != null) ...[
            const SizedBox(height: 12),
            AppDropdown<bool>(
              key: const Key('import-date-order'),
              value: _dayFirst,
              decoration: const InputDecoration(labelText: 'Date order'),
              options: [
                DropdownOption(
                  value: true,
                  label:
                      'Day first: ${ambiguous.text} is '
                      '${date.format(ambiguous.dayFirst)}',
                  fieldLabel: 'Day first',
                ),
                DropdownOption(
                  value: false,
                  label:
                      'Month first: ${ambiguous.text} is '
                      '${date.format(ambiguous.monthFirst)}',
                  fieldLabel: 'Month first',
                ),
              ],
              onChanged: _loading ? null : (value) => _setDayFirst(value!),
            ),
            const SizedBox(height: 4),
            Text(
              '${ambiguous.text} is read as '
              '${date.format(_dayFirst ? ambiguous.dayFirst : ambiguous.monthFirst)}.',
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 12),
          RadioGroup<ImportMode>(
            groupValue: _mode,
            onChanged: (value) => setState(() => _mode = value!),
            child: Column(
              children: [
                radio(ImportMode.add, 'Add', _addEffect),
                radio(ImportMode.replace, 'Replace', _replaceEffect),
              ],
            ),
          ),
          for (final note in notes) ...[const SizedBox(height: 12), Text(note)],
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(
              errorMessage(error),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed:
              _loading || error != null || _preview.changes(_mode).isEmpty
              ? null
              : () => Navigator.pop<ImportChoice>(context, (
                  mode: _mode,
                  dayFirst: _dayFirst,
                  preview: _preview,
                )),
          child: const Text('Import'),
        ),
      ],
    );
  }
}
