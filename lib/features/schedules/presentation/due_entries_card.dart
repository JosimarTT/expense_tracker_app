import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/card_header.dart';
import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/money/money_format.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../profiles/domain/category_options.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/category_avatar.dart';
import '../../transactions/domain/entities/financial_transaction.dart';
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

  Widget _entry(TransactionSchedule schedule, TransactionCategory? category) {
    final theme = Theme.of(context);
    final semantic = theme.extension<AppSemanticColors>()!;
    final (sign, color) = switch (schedule.type) {
      TransactionType.income => ('+', semantic.income),
      TransactionType.expense => ('-', semantic.expense),
      TransactionType.savings => ('', semantic.info),
    };
    final money = formatMoney(
      schedule.amountMinor,
      widget.profile.currencyCode,
      widget.profile.currencyScale,
      locale: View.of(context).platformDispatcher.locale.toString(),
    );
    final amountText = '$sign$money';
    final amount = Text(
      amountText,
      style: theme.textTheme.titleMedium?.copyWith(color: color),
    );
    final confirm = Text(
      'Confirm',
      style: theme.textTheme.labelLarge?.copyWith(
        color: theme.textButtonTheme.style?.foregroundColor?.resolve({}),
      ),
    );
    // Same rule as the transaction rows.
    final sideAmount =
        MediaQuery.sizeOf(context).width >= 390 &&
        MediaQuery.textScalerOf(context).scale(16) <= 20 &&
        amountText.length <= 16;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: CategoryAvatar(
          colorArgb:
              category?.colorArgb ?? CategoryPresentationOptions.neutralColor,
          iconKey: category?.iconKey ?? 'category',
        ),
        title: Text(schedule.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Due ${DateFormat.yMMMd().format(schedule.nextDate!)}'),
            if (!sideAmount) ...[amount, confirm],
          ],
        ),
        trailing: sideAmount
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [amount, confirm],
              )
            : null,
        onTap: () => showAdaptiveForm<void>(
          context: context,
          builder: (_) =>
              ConfirmEntryDialog(profile: widget.profile, schedule: schedule),
        ),
      ),
    );
  }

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
    final categories = {
      for (final category
          in ref.watch(categoriesProvider(widget.profile.id)).value ??
              const <TransactionCategory>[])
        category.id: category,
    };
    return Card(
      key: const Key('due-entries'),
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CardHeader(
              title: 'Due entries (${due.length})',
              action: TextButton(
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
            ),
            for (final (index, schedule) in due.take(_maxShown).indexed) ...[
              SizedBox(height: index == 0 ? 4 : 8),
              _entry(schedule, categories[schedule.categoryId]),
            ],
          ],
        ),
      ),
    );
  }
}
