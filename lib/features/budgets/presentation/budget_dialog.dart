import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/providers.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/money/decimal_input.dart';
import '../../../core/money/latin_digits.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../domain/budget_rule.dart';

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

  /// Earlier budget in use this month, which prefills a new one. Ignored when
  /// editing.
  final BudgetRule? template;

  @override
  ConsumerState<BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends ConsumerState<BudgetDialog> {
  static const _bucketIds = ['needs', 'wants', 'savings'];
  static const _bucketNames = ['Needs', 'Wants', 'Savings'];
  late final BudgetRule? _source = widget.existing ?? widget.template;
  late final List<TextEditingController> _percentages = List.generate(3, (
    index,
  ) {
    final source = _source?.buckets
        .where((bucket) => bucket.id == _bucketIds[index])
        .firstOrNull;
    final bps = source?.allocationBps ?? [5000, 3000, 2000][index];
    return TextEditingController(text: '${bps ~/ 100}');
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
    if (_saving) return;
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
              id: _bucketIds[index],
              name:
                  widget.existing?.buckets
                      .where((bucket) => bucket.id == _bucketIds[index])
                      .firstOrNull
                      ?.name ??
                  _bucketNames[index],
              allocationBps:
                  parseScaledDecimal(_percentages[index].text, 0) * 100,
            ),
        ],
      );
      await ref.read(budgetRepositoryProvider).save(rule);
      if (mounted) Navigator.pop(context);
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = context.l10n.saveBudgetFailed(
            errorMessage(context.l10n, error),
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AdaptiveForm(
    saving: _saving,
    dialogWidth: 400,
    title: context.l10n.monthlyBudget,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        Text(context.l10n.percentNote),
        if (widget.existing == null && widget.template != null)
          Text(
            context.l10n.usingBudgetFrom(
              DateFormat.yMMMM().format(widget.template!.month),
              DateFormat.yMMMM().format(widget.month),
            ),
          ),
        for (var index = 0; index < 3; index++)
          TextField(
            controller: _percentages[index],
            inputFormatters: [
              const LatinDigitsFormatter(),
              FilteringTextInputFormatter.digitsOnly,
            ],
            enabled: !_saving,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText:
                  '${[context.l10n.needs, context.l10n.wants, context.l10n.typeSavings][index]} (%)',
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
      FilledButton(
        onPressed: _saving ? null : _save,
        child: Text(_saving ? context.l10n.saving : context.l10n.saveBudget),
      ),
    ],
  );
}
