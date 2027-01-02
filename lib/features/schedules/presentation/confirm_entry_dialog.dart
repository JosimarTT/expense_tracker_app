import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/device_locale.dart';
import '../../../app/providers.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/decimal_input.dart';
import '../../../core/money/money_format.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../profiles/domain/profile.dart';
import '../domain/transaction_schedule.dart';

/// Posts the next due entry of [schedule], optionally with another amount, or
/// skips it.
class ConfirmEntryDialog extends ConsumerStatefulWidget {
  const ConfirmEntryDialog({
    required this.profile,
    required this.schedule,
    super.key,
  });
  final LocalProfile profile;
  final TransactionSchedule schedule;

  @override
  ConsumerState<ConfirmEntryDialog> createState() => _ConfirmEntryDialogState();
}

class _ConfirmEntryDialogState extends ConsumerState<ConfirmEntryDialog> {
  late final _decimalSeparator = inputDecimalSeparator(deviceLocale(context));
  late final _amountFormatter = AmountInputFormatter(
    widget.profile.currencyScale,
    decimalSeparator: _decimalSeparator,
  );
  late final _amount = TextEditingController(
    text: formatScaledDecimal(
      widget.schedule.amountMinor,
      widget.profile.currencyScale,
      decimalSeparator: _decimalSeparator,
    ),
  );
  bool _posting = false;
  bool _skipping = false;
  bool get _busy => _posting || _skipping;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _postOrSkip({required bool skip}) async {
    setState(() {
      _posting = !skip;
      _skipping = skip;
      _error = null;
    });
    try {
      await ref
          .read(scheduleRepositoryProvider)
          .postOrSkip(
            profileId: widget.profile.id,
            scheduleId: widget.schedule.id,
            expectedIndex: widget.schedule.nextIndex,
            now: DateTime.now(),
            skip: skip,
            amountMinor: skip
                ? null
                : parseScaledDecimal(
                    _amount.text,
                    widget.profile.currencyScale,
                  ),
          );
      if (mounted) Navigator.pop(context);
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _posting = _skipping = false;
          final reason = errorMessage(context.l10n, error);
          _error = skip
              ? context.l10n.skipEntryFailed(reason)
              : context.l10n.postEntryFailed(reason);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AdaptiveForm(
    saving: _busy,
    title: context.l10n.confirmEntry,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.schedule.name,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(
          context.l10n.dueOn(
            DateFormat.yMMMd().format(widget.schedule.nextDate!),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _amount,
          inputFormatters: [_amountFormatter],
          enabled: !_busy,
          keyboardType: TextInputType.numberWithOptions(
            decimal: widget.profile.currencyScale > 0,
          ),
          decoration: InputDecoration(
            labelText: context.l10n.amountIn(widget.profile.currencyCode),
            helperText: context.l10n.changesThisOnly,
            helperMaxLines: 3,
            errorText: _error,
            errorMaxLines: 5,
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: Text(context.l10n.cancel),
      ),
      TextButton(
        onPressed: _busy ? null : () => _postOrSkip(skip: true),
        child: Text(context.l10n.skipEntry),
      ),
      FilledButton(
        onPressed: _busy ? null : () => _postOrSkip(skip: false),
        child: Text(_posting ? context.l10n.posting : context.l10n.postEntry),
      ),
    ],
  );
}
