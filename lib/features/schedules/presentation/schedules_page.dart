import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../profiles/presentation/profile_money.dart';
import '../../../app/providers.dart';
import '../../../app/today_provider.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../../core/widgets/message_card.dart';
import '../../profiles/domain/category_options.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/category_avatar.dart';
import '../../transactions/presentation/transaction_type_icon.dart';
import '../domain/transaction_schedule.dart';
import 'confirm_entry_dialog.dart';
import 'due_entries_dialog.dart';
import 'schedule_editor_dialog.dart';
import '../../profiles/domain/category.dart';

class SchedulesPage extends ConsumerStatefulWidget {
  const SchedulesPage({required this.profile, super.key});
  final LocalProfile profile;

  @override
  ConsumerState<SchedulesPage> createState() => _SchedulesPageState();
}

enum _Status {
  due('Due'),
  upcoming('Upcoming'),
  paused('Paused'),
  completed('Completed');

  const _Status(this.label);
  final String label;

  static _Status of(TransactionSchedule schedule, DateTime now) {
    if (schedule.nextDate == null) return completed;
    if (schedule.paused) return paused;
    return schedule.isDue(now) ? due : upcoming;
  }
}

class _SchedulesPageState extends ConsumerState<SchedulesPage> {
  bool _busy = false;
  String? _error;

  String _recurrence(TransactionSchedule schedule) {
    if (schedule.repeatUnit == RepeatUnit.once) return 'One-time';
    if (schedule.interval == 1) return 'Every ${schedule.repeatUnit.name}';
    return 'Every ${schedule.interval} ${schedule.repeatUnit.name}s';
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
            .postDueAutomatic(widget.profile.id, DateTime.now()),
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
      await repo.postDueAutomatic(widget.profile.id, now);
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
    final today = ref.watch(todayProvider);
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
                        .postDueAutomatic(widget.profile.id, DateTime.now()),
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
                    data: (items) => _list(items, categories.value, today),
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
    DateTime today,
  ) {
    final sorted = [...items]
      ..sort((a, b) {
        final byDate = (a.nextDate ?? DateTime.utc(9999)).compareTo(
          b.nextDate ?? DateTime.utc(9999),
        );
        return byDate != 0
            ? byDate
            : a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        const MessageCard(
          'Planned entries count toward totals only after you confirm them. Automatic entries post when you open the app, or at midnight while it is open.',
        ),
        if (sorted.isEmpty) ...const [
          SizedBox(height: 16),
          MessageCard('No schedules yet.', icon: Icons.event_repeat),
        ],
        for (final status in _Status.values)
          ..._group(
            status,
            [
              for (final schedule in sorted)
                if (_Status.of(schedule, today) == status) schedule,
            ],
            categories,
            today,
          ),
      ],
    );
  }

  List<Widget> _group(
    _Status status,
    List<TransactionSchedule> schedules,
    List<TransactionCategory>? categories,
    DateTime today,
  ) {
    if (schedules.isEmpty) return const [];
    final heading = Text(
      status.label,
      key: ValueKey('schedule-group-${status.name}'),
      style: Theme.of(context).textTheme.labelLarge,
    );
    final planned = [
      if (status == _Status.due)
        for (final schedule in schedules)
          if (!schedule.automatic) schedule,
    ];
    final entries = planned.fold(
      0,
      (sum, schedule) => sum + schedule.dueCount(today),
    );
    return [
      if (entries > 1)
        // The button's touch target supplies most of the heading's spacing.
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              heading,
              TextButton(
                onPressed: _busy
                    ? null
                    : () => showAdaptiveForm<void>(
                        context: context,
                        builder: (_) => DueEntriesDialog(
                          profile: widget.profile,
                          schedules: planned,
                        ),
                      ),
                child: const Text('Confirm or skip all'),
              ),
            ],
          ),
        )
      else
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: heading,
        ),
      for (final (index, schedule) in schedules.indexed) ...[
        if (index > 0) const SizedBox(height: 8),
        _card(schedule, status, categories),
      ],
    ];
  }

  Widget _card(
    TransactionSchedule schedule,
    _Status status,
    List<TransactionCategory>? categories,
  ) {
    final theme = Theme.of(context);
    final semantic = theme.extension<AppSemanticColors>()!;
    final formattedAmount = formatProfileMoney(
      context,
      widget.profile,
      schedule.amountMinor,
    );
    final category = categories
        ?.where((category) => category.id == schedule.categoryId)
        .firstOrNull;
    final colorArgb = category?.colorArgb ?? CategoryOptions.neutralColor;
    final tinted = status == _Status.due || status == _Status.upcoming;
    // Muted text and icons are too faint on the tint.
    final onTint = tinted ? theme.textTheme.bodyLarge?.color : null;
    final nextDate = schedule.nextDate;
    final date = nextDate == null
        ? null
        : Text(
            '${status == _Status.due ? 'Due' : 'Next'} ${DateFormat.yMMMd().format(nextDate)}',
          );
    return Card(
      margin: EdgeInsets.zero,
      color: tinted
          ? CategoryAvatar.rowTint(theme.colorScheme, colorArgb)
          : null,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CategoryAvatar(
                  colorArgb: colorArgb,
                  iconKey: category?.iconKey ?? 'category',
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DefaultTextStyle.merge(
                    style: TextStyle(color: onTint),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Keeps the name clear of the menu button.
                        Padding(
                          padding: const EdgeInsets.only(right: 36),
                          child: Text(
                            schedule.name,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        Text(
                          '${schedule.type.amountSign}$formattedAmount',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: schedule.type.foregroundColor(semantic),
                          ),
                        ),
                        Text(
                          '${_recurrence(schedule)}${schedule.automatic ? ' · Automatic' : ''}',
                        ),
                        if (schedule.endDate != null)
                          Text(
                            'Until ${DateFormat.yMMMd().format(schedule.endDate!)}',
                          ),
                        if (category?.isArchived ?? false)
                          Text(
                            'Category archived. Restore it or edit this schedule before posting.',
                            style: TextStyle(
                              color: semantic.onExpenseContainer,
                            ),
                          ),
                        if (status == _Status.due && !schedule.automatic)
                          // The button moves below the date when both do not fit.
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 12,
                            children: [date!, _confirmButton(schedule)],
                          )
                        else
                          ?date,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Its own padding puts the dots 16px from the edge, level with the name.
          Positioned(
            top: 4,
            right: 4,
            child: _menu(
              schedule,
              categories,
              due: status == _Status.due,
              now: DateTime.now(),
              iconColor: onTint,
            ),
          ),
        ],
      ),
    );
  }

  Widget _confirmButton(TransactionSchedule schedule) => FilledButton(
    onPressed: _busy
        ? null
        : () => showAdaptiveForm<void>(
            context: context,
            builder: (_) =>
                ConfirmEntryDialog(profile: widget.profile, schedule: schedule),
          ),
    child: Text('Confirm', semanticsLabel: 'Confirm ${schedule.name} entry'),
  );

  Widget _menu(
    TransactionSchedule schedule,
    List<TransactionCategory>? categories, {
    required bool due,
    required DateTime now,
    required Color? iconColor,
  }) {
    final repository = ref.read(scheduleRepositoryProvider);
    return PopupMenuButton<VoidCallback>(
      tooltip: 'Actions for ${schedule.name}',
      enabled: !_busy,
      iconColor: iconColor,
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        if (due)
          PopupMenuItem(
            value: () => _run(
              () => repository.postOrSkip(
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
