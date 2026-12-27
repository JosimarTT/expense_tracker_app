import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/providers.dart';
import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/decimal_input.dart';
import '../../../core/money/money_format.dart';
import '../domain/entities/budget_rule.dart';

class BudgetDialog extends ConsumerStatefulWidget {
  const BudgetDialog({
    required this.profileId,
    required this.month,
    this.existing,
    this.template,
    super.key,
  });

  final String profileId;
  final DateTime month;
  final BudgetRule? existing;

  /// Earlier budget that prefills a new one. Ignored when editing.
  final BudgetRule? template;

  @override
  ConsumerState<BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends ConsumerState<BudgetDialog> {
  static const _ids = ['needs', 'wants', 'savings'];
  static const _names = ['Needs', 'Wants', 'Savings'];
  late final BudgetRule? _source = widget.existing ?? widget.template;
  late final _decimalSeparator = inputDecimalSeparator(
    View.of(context).platformDispatcher.locale.toString(),
  );
  late final List<TextEditingController> _percentages = List.generate(3, (
    index,
  ) {
    final source = _source?.buckets
        .where((bucket) => bucket.id == _ids[index])
        .firstOrNull;
    final bps = source?.allocationBps ?? [5000, 3000, 2000][index];
    return TextEditingController(
      text: formatScaledDecimal(bps, 2, decimalSeparator: _decimalSeparator),
    );
  });
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in _percentages) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final rule = BudgetRule(
        id: widget.existing?.id ?? ref.read(idGeneratorProvider).generate(),
        profileId: widget.profileId,
        name: widget.existing?.name ?? 'Monthly allocation',
        month: widget.month,
        buckets: [
          for (var index = 0; index < 3; index++)
            BudgetBucket(
              id: _ids[index],
              name:
                  widget.existing?.buckets
                      .where((bucket) => bucket.id == _ids[index])
                      .firstOrNull
                      ?.name ??
                  _names[index],
              allocationBps: parseScaledDecimal(_percentages[index].text, 2),
            ),
        ],
      );
      await ref.read(budgetRepositoryProvider).save(rule);
      if (mounted) Navigator.pop(context);
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save budget: $error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Monthly budget'),
    content: SizedBox(
      width: 400,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Percentages must total 100%. All savings transactions count toward the Savings target, separately from expenses.',
            ),
            if (widget.existing == null && widget.template != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'Copied from ${DateFormat.yMMMM().format(widget.template!.month)}. Review and save.',
                ),
              ),
            for (var index = 0; index < 3; index++)
              TextField(
                controller: _percentages[index],
                inputFormatters: [
                  AmountInputFormatter(2, decimalSeparator: _decimalSeparator),
                ],
                enabled: !_saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: '${_names[index]} (%)'),
              ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: Text(_saving ? 'Saving...' : 'Save budget'),
      ),
    ],
  );
}
