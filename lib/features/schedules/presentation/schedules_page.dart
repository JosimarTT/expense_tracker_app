import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/providers.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/money/money_format.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../../core/widgets/card_header.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../../core/widgets/message_card.dart';
import '../../profiles/domain/profile.dart';
import '../domain/transaction_schedule.dart';
import 'confirm_entry_dialog.dart';
import 'schedule_editor_dialog.dart';

class SchedulesPage extends ConsumerStatefulWidget {
  const SchedulesPage({required this.profile, super.key});
  final LocalProfile profile;

  @override
  ConsumerState<SchedulesPage> createState() => _SchedulesPageState();
}

class _SchedulesPageState extends ConsumerState<SchedulesPage>
    with WidgetsBindingObserver {
  bool _busy = false;
  String? _error;

  String _recurrence(TransactionSchedule schedule) {
    if (schedule.repeatUnit == RepeatUnit.once) return 'One-time';
    return 'Every ${schedule.interval} ${schedule.repeatUnit.name}${schedule.interval == 1 ? '' : 's'}';
  }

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
    if (state == AppLifecycleState.resumed) setState(() {});
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on Object catch (error) {
      if (mounted) {
        setState(
          () => _error = 'Schedule action failed: ${errorMessage(error)}',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit(
    TransactionSchedule? existing,
    List<TransactionCategory> categories,
  ) async {
    final saved = await showAdaptiveForm<bool>(
      context: context,
      builder: (_) => ScheduleEditorDialog(
        profile: widget.profile,
        categories: categories,
        existing: existing,
      ),
    );
    if (saved == true && mounted) {
      await _run(
        () => ref
            .read(scheduleRepositoryProvider)
            .processDue(widget.profile.id, DateTime.now()),
      );
    }
  }

  Future<void> _resume(TransactionSchedule schedule) async {
    final missed = schedule.missedBefore(DateTime.now());
    var skip = false;
    if (missed > 0) {
      final entries = missed == 1 ? '1 entry' : '$missed entries';
      final choice = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Resume schedule?'),
          content: Text(
            '"${schedule.name}" missed $entries before today. '
            '${schedule.automatic ? 'Post them now' : 'Keep them to confirm one by one'}, '
            'or skip them? Skipped entries cannot be brought back.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Stay paused'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Skip missed'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                schedule.automatic ? 'Post missed' : 'Keep to confirm',
              ),
            ),
          ],
        ),
      );
      if (choice == null || !mounted) return;
      skip = choice;
    }
    await _run(() async {
      final repo = ref.read(scheduleRepositoryProvider);
      final now = DateTime.now();
      await repo.setPaused(
        profileId: widget.profile.id,
        scheduleId: schedule.id,
        paused: false,
        skipBefore: skip ? now : null,
      );
      await repo.processDue(widget.profile.id, now);
    });
  }

  Future<void> _cancel(TransactionSchedule schedule) async {
    final confirmed = await confirmDelete(
      context,
      title: 'Cancel schedule?',
      message: 'Future entries will stop. Transactions already posted remain unchanged.',
      confirmLabel: 'Cancel schedule',
      cancelLabel: 'Keep schedule',
    );
    if (confirmed && mounted) {
      await _run(
        () => ref
            .read(scheduleRepositoryProvider)
            .delete(profileId: widget.profile.id, scheduleId: schedule.id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final schedules = ref.watch(schedulesProvider(widget.profile.id));
    final categories = ref.watch(categoriesProvider(widget.profile.id));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scheduled transactions'),
        actions: [
          IconButton(
            tooltip: 'Process due schedules',
            onPressed: _busy
                ? null
                : () => _run(
                    () => ref
                        .read(scheduleRepositoryProvider)
                        .processDue(widget.profile.id, DateTime.now()),
                  ),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (_busy) const LinearProgressIndicator(),
                if (categories.hasError)
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(categoriesProvider(widget.profile.id)),
                    child: const Text('Could not load categories. Retry'),
                  ),
                Expanded(
                  child: schedules.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, _) => Center(
                      child: TextButton(
                        onPressed: () => ref.invalidate(
                          schedulesProvider(widget.profile.id),
                        ),
                        child: const Text(
                          'Could not load schedules. Tap to retry.',
                        ),
                      ),
                    ),
                    data: (items) => _list(items, categories.value),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton.icon(
                    onPressed: _busy || !_canEdit(categories.value)
                        ? null
                        : () => _edit(null, categories.requireValue),
                    icon: const Icon(Icons.add),
                    label: const Text('Add schedule'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// A schedule needs at least one category it can post to.
  bool _canEdit(List<TransactionCategory>? categories) =>
      categories?.any(
        (category) => !category.isArchived && !category.isSystem,
      ) ??
      false;

  Widget _list(
    List<TransactionSchedule> items,
    List<TransactionCategory>? categories,
  ) {
    final sorted = [...items]
      ..sort(
        (a, b) => (a.nextDate ?? DateTime.utc(9999)).compareTo(
          b.nextDate ?? DateTime.utc(9999),
        ),
      );
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        const MessageCard(
          'Planned entries do not affect totals until confirmed. Automatic entries are processed on app launch/resume. No background execution or notifications.',
        ),
        const SizedBox(height: 16),
        if (sorted.isEmpty)
          const MessageCard('No schedules yet.', icon: Icons.event_repeat),
        for (final (index, schedule) in sorted.indexed) ...[
          if (index > 0) const SizedBox(height: 8),
          _card(schedule, categories),
        ],
      ],
    );
  }

  Widget _card(
    TransactionSchedule schedule,
    List<TransactionCategory>? categories,
  ) {
    final now = DateTime.now();
    final due = schedule.isDue(now);
    final money = formatMoney(
      schedule.amountMinor,
      widget.profile.currencyCode,
      widget.profile.currencyScale,
      locale: View.of(context).platformDispatcher.locale.toString(),
    );
    final status = schedule.paused
        ? 'Paused'
        : due
        ? 'Due / overdue'
        : 'Upcoming';
    final archived =
        categories?.any(
          (category) =>
              category.id == schedule.categoryId && category.isArchived,
        ) ??
        false;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        // CardHeader and its menu button bring the rest of the top spacing.
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CardHeader(
              title: schedule.name,
              action: _menu(schedule, categories, due: due, now: now),
            ),
            Text('${schedule.type.label} · $money'),
            Text(
              schedule.nextDate == null
                  ? 'Completed'
                  : '$status: ${DateFormat.yMMMd().format(schedule.nextDate!)}',
            ),
            Text(
              schedule.automatic
                  ? 'Automatic'
                  : 'Planned - confirmation required',
            ),
            Text(_recurrence(schedule)),
            if (schedule.endDate != null)
              Text('Through ${DateFormat.yMMMd().format(schedule.endDate!)}'),
            if (archived)
              const Text(
                'Category archived. Restore it or edit this schedule before posting.',
              ),
            if (!schedule.automatic && due) ...[
              const SizedBox(height: 16),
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
                child: const Text('Confirm entry'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _menu(
    TransactionSchedule schedule,
    List<TransactionCategory>? categories, {
    required bool due,
    required DateTime now,
  }) {
    final repository = ref.read(scheduleRepositoryProvider);
    return PopupMenuButton<VoidCallback>(
      tooltip: 'Actions for ${schedule.name}',
      enabled: !_busy,
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        if (due)
          PopupMenuItem(
            value: () => _run(
              () => repository.resolve(
                profileId: widget.profile.id,
                scheduleId: schedule.id,
                expectedIndex: schedule.nextIndex,
                now: now,
                skip: true,
              ),
            ),
            child: const Text('Skip entry'),
          ),
        PopupMenuItem(
          enabled: _canEdit(categories),
          value: () => _edit(schedule, categories!),
          child: const Text('Edit'),
        ),
        if (schedule.nextDate != null)
          PopupMenuItem(
            value: schedule.paused
                ? () => _resume(schedule)
                : () => _run(
                    () => repository.setPaused(
                      profileId: widget.profile.id,
                      scheduleId: schedule.id,
                      paused: true,
                    ),
                  ),
            child: Text(schedule.paused ? 'Resume' : 'Pause'),
          ),
        PopupMenuItem(
          value: () => _cancel(schedule),
          child: Text(
            'Cancel schedule',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ],
    );
  }
}
