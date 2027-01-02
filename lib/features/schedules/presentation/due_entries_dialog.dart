import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../../core/widgets/amount_placement.dart';
import '../../profiles/domain/category.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/profile_money.dart';
import '../../transactions/presentation/transaction_type_icon.dart';
import '../domain/transaction_schedule.dart';

/// Posts or skips every due entry of the ticked [schedules] at once.
class DueEntriesDialog extends ConsumerStatefulWidget {
  const DueEntriesDialog({
    required this.profile,
    required this.schedules,
    super.key,
  });
  final LocalProfile profile;

  /// Due planned schedules, oldest first.
  final List<TransactionSchedule> schedules;

  @override
  ConsumerState<DueEntriesDialog> createState() => _DueEntriesDialogState();
}

class _DueEntriesDialogState extends ConsumerState<DueEntriesDialog> {
  // Fixed when the form opens, so what it lists is what gets processed.
  final _now = clock.now();
  final _errorKey = GlobalKey();

  /// Rows the user ticked or unticked, by schedule ID.
  final _choices = <String, bool>{};
  bool _posting = false;
  bool _skipping = false;
  bool get _busy => _posting || _skipping;
  String? _error;

  Future<void> _postOrSkip(
    List<TransactionSchedule> schedules, {
    required bool skip,
  }) async {
    setState(() {
      _posting = !skip;
      _skipping = skip;
      _error = null;
    });
    try {
      await ref
          .read(scheduleRepositoryProvider)
          .postOrSkipAllDue(
            profileId: widget.profile.id,
            expectedIndexes: {
              for (final schedule in schedules) schedule.id: schedule.nextIndex,
            },
            now: _now,
            skip: skip,
          );
      if (mounted) Navigator.pop(context);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _posting = _skipping = false;
        final reason = errorMessage(context.l10n, error);
        _error = skip
            ? context.l10n.skipEntriesFailed(reason)
            : context.l10n.postEntriesFailed(reason);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final shown = _errorKey.currentContext;
        if (shown != null) Scrollable.ensureVisible(shown);
      });
    }
  }

  Widget _row(TransactionSchedule schedule, bool ticked, bool archived) {
    final theme = Theme.of(context);
    final count = schedule.dueCount(_now);
    final first = DateFormat.yMMMd().format(schedule.nextDate!);
    final total = formatProfileTotal(
      context,
      widget.profile,
      BigInt.from(schedule.amountMinor) * BigInt.from(count),
    );
    final amountText = '${schedule.type.amountSign}$total';
    final amount = Text(
      amountText,
      style: theme.textTheme.titleMedium?.copyWith(
        color: schedule.type.amountColor(theme.extension<AppSemanticColors>()!),
      ),
    );
    final sideAmount = fitsAmountBeside(context, amountText);
    return CheckboxListTile(
      key: Key('due-${schedule.id}'),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(schedule.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.entriesSince(count, first)),
          if (!sideAmount) amount,
          if (archived)
            Text(
              context.l10n.archivedSkipOnly,
              style: TextStyle(color: theme.colorScheme.error),
            ),
        ],
      ),
      secondary: sideAmount ? amount : null,
      value: ticked,
      onChanged: _busy
          ? null
          : (value) => setState(() => _choices[schedule.id] = value!),
    );
  }

  @override
  Widget build(BuildContext context) {
    final archived = {
      for (final category
          in ref.watch(categoriesProvider(widget.profile.id)).value ??
              const <TransactionCategory>[])
        if (category.isArchived) category.id,
    };
    bool isTicked(TransactionSchedule schedule) =>
        _choices[schedule.id] ?? !archived.contains(schedule.categoryId);
    final ticked = widget.schedules.where(isTicked).toList();
    final entries = ticked.fold(
      0,
      (sum, schedule) => sum + schedule.dueCount(_now),
    );
    final canPost =
        entries > 0 &&
        !ticked.any((schedule) => archived.contains(schedule.categoryId));
    return AdaptiveForm(
      saving: _busy,
      dialogWidth: 400,
      title: context.l10n.dueEntries,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.l10n.dueEntriesNote),
          const SizedBox(height: 12),
          if (_error != null)
            Text(
              _error!,
              key: _errorKey,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          for (final schedule in widget.schedules)
            _row(
              schedule,
              isTicked(schedule),
              archived.contains(schedule.categoryId),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        TextButton(
          onPressed: _busy || entries == 0
              ? null
              : () => _postOrSkip(ticked, skip: true),
          child: Text(
            _skipping ? context.l10n.skipping : context.l10n.skipCount(entries),
          ),
        ),
        FilledButton(
          onPressed: _busy || !canPost
              ? null
              : () => _postOrSkip(ticked, skip: false),
          child: Text(
            _posting ? context.l10n.posting : context.l10n.postCount(entries),
          ),
        ),
      ],
    );
  }
}
