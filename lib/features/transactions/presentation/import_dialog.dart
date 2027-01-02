import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/error_message.dart';
import '../../../core/l10n/l10n.dart';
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

  String get _addEffect => [
    context.l10n.importNew(_preview.add.added),
    if (_preview.onDevice > 0) context.l10n.importKept(_preview.onDevice),
  ].join(' ');

  String get _replaceEffect {
    final replace = _preview.replace;
    return context.l10n.importMatch(
      replace.added,
      replace.changed,
      replace.deleted,
    );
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
    final l10n = context.l10n;
    final notes = [
      if (categories.isNotEmpty)
        l10n.importNewCategories(categories.join(', ')),
      if (_preview.withoutId case final count when count > 0)
        l10n.importWithoutId(count),
      if (_preview.unusedMoney case final count when count > 0)
        l10n.importUnusedMoney(count),
    ];
    final error = _error;
    return AdaptiveForm(
      saving: false,
      dialogWidth: 400,
      title: l10n.importTitle,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.importSummary(_preview.transactions, widget.profileName)),
          if (ambiguous != null) ...[
            const SizedBox(height: 12),
            AppDropdown<bool>(
              key: const Key('import-date-order'),
              value: _dayFirst,
              decoration: InputDecoration(labelText: l10n.dateOrder),
              options: [
                DropdownOption(
                  value: true,
                  label: l10n.dayFirstExample(
                    ambiguous.text,
                    date.format(ambiguous.dayFirst),
                  ),
                  fieldLabel: l10n.dayFirst,
                ),
                DropdownOption(
                  value: false,
                  label: l10n.monthFirstExample(
                    ambiguous.text,
                    date.format(ambiguous.monthFirst),
                  ),
                  fieldLabel: l10n.monthFirst,
                ),
              ],
              onChanged: _loading ? null : (value) => _setDayFirst(value!),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.dateReadAs(
                ambiguous.text,
                date.format(
                  _dayFirst ? ambiguous.dayFirst : ambiguous.monthFirst,
                ),
              ),
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 12),
          RadioGroup<ImportMode>(
            groupValue: _mode,
            onChanged: (value) => setState(() => _mode = value!),
            child: Column(
              children: [
                radio(ImportMode.add, l10n.importAdd, _addEffect),
                radio(ImportMode.replace, l10n.replace, _replaceEffect),
              ],
            ),
          ),
          for (final note in notes) ...[const SizedBox(height: 12), Text(note)],
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(
              errorMessage(l10n, error),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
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
          child: Text(l10n.importAction),
        ),
      ],
    );
  }
}
