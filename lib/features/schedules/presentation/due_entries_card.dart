import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/providers.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/money/money_format.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../profiles/domain/profile.dart';
import '../domain/transaction_schedule.dart';
import 'confirm_entry_dialog.dart';
import 'schedules_page.dart';

/// Entries waiting for confirmation on Home. Takes no space when none are due.
class DueEntriesCard extends ConsumerStatefulWidget {
  const DueEntriesCard({required this.profile, super.key});
  final LocalProfile profile;

  @override
  ConsumerState<DueEntriesCard> createState() => _DueEntriesCardState();
}

class _DueEntriesCardState extends ConsumerState<DueEntriesCard>
    with WidgetsBindingObserver {
  static const _maxShown = 3;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The day may have changed since the last build.
    if (state == AppLifecycleState.resumed) setState(() {});
  }

  Future<void> _skip(TransactionSchedule schedule) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(scheduleRepositoryProvider)
          .resolve(
            profileId: widget.profile.id,
            scheduleId: schedule.id,
            expectedIndex: schedule.nextIndex,
            now: DateTime.now(),
            skip: true,
          );
    } on Object catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not skip entry: ${errorMessage(error)}');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _entry(TransactionSchedule schedule) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        children: [
          Text(schedule.name, style: Theme.of(context).textTheme.titleSmall),
          Text(
            formatMoney(
              schedule.amountMinor,
              widget.profile.currencyCode,
              widget.profile.currencyScale,
              locale: View.of(context).platformDispatcher.locale.toString(),
            ),
          ),
        ],
      ),
      Text('Due ${DateFormat.yMMMd().format(schedule.nextDate!)}'),
      Wrap(
        alignment: WrapAlignment.end,
        spacing: 8,
        children: [
          TextButton(
            onPressed: _busy ? null : () => _skip(schedule),
            child: Text('Skip', semanticsLabel: 'Skip ${schedule.name}'),
          ),
          FilledButton(
            onPressed: _busy
                ? null
                : () => showAdaptiveForm<void>(
                    context: context,
                    builder: (_) => ConfirmEntryDialog(
                      profile: widget.profile,
                      schedule: schedule,
                    ),
                  ),
            child: Text('Confirm', semanticsLabel: 'Confirm ${schedule.name}'),
          ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final schedules = ref.watch(schedulesProvider(widget.profile.id));
    if (schedules.hasError) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextButton(
          onPressed: () => ref.invalidate(schedulesProvider(widget.profile.id)),
          child: const Text('Could not load due entries. Retry'),
        ),
      );
    }
    final now = DateTime.now();
    final due = [
      for (final schedule in schedules.value ?? const <TransactionSchedule>[])
        if (!schedule.automatic && schedule.isDue(now)) schedule,
    ]..sort((a, b) => a.nextDate!.compareTo(b.nextDate!));
    if (due.isEmpty) return const SizedBox.shrink();
    return Card(
      key: const Key('due-entries'),
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Due entries (${due.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SchedulesPage(profile: widget.profile),
                    ),
                  ),
                  child: const Text(
                    'View all',
                    semanticsLabel: 'View all schedules',
                  ),
                ),
              ],
            ),
            for (final schedule in due.take(_maxShown)) ...[
              const SizedBox(height: 8),
              _entry(schedule),
            ],
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    );
  }
}
