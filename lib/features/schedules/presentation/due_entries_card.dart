import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../profiles/presentation/profile_money.dart';
import '../../../core/widgets/section_header.dart';
import '../../../app/providers.dart';
import '../../../app/today_provider.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_palette.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../profiles/domain/category_options.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/category_avatar.dart';
import '../../transactions/presentation/transaction_type_icon.dart';
import '../domain/transaction_schedule.dart';
import 'confirm_entry_dialog.dart';
import 'due_entries_dialog.dart';
import 'schedules_page.dart';
import '../../profiles/domain/category.dart';

/// Entries waiting for confirmation on Home. Takes no space when none are due.
class DueEntriesCard extends ConsumerWidget {
  const DueEntriesCard({required this.profile, super.key});
  final LocalProfile profile;

  static const _maxShown = 3;

  Widget _entry(
    BuildContext context,
    TransactionSchedule schedule,
    TransactionCategory? category,
  ) {
    final theme = Theme.of(context);
    final semantic = theme.extension<AppSemanticColors>()!;
    final color = schedule.type.amountColor(semantic);
    final formattedAmount = formatProfileMoney(
      context,
      profile,
      schedule.amountMinor,
    );
    final amount = Text(
      '${schedule.type.amountSign}$formattedAmount',
      style: theme.textTheme.titleMedium?.copyWith(color: color),
    );
    void open() => showAdaptiveForm<void>(
      context: context,
      builder: (_) => ConfirmEntryDialog(profile: profile, schedule: schedule),
    );
    // Small and tonal on purpose: the whole card is the large touch target.
    final confirm = FilledButton(
      style: FilledButton.styleFrom(
        // The dark primary container barely differs from the card.
        backgroundColor: theme.brightness == Brightness.dark
            ? theme.extension<AppPalette>()!.darkChipSelected
            : theme.colorScheme.primaryContainer,
        foregroundColor: theme.colorScheme.onPrimaryContainer,
        minimumSize: const Size(64, 40),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: theme.textTheme.labelLarge,
      ),
      onPressed: open,
      child: Text('Confirm', semanticsLabel: 'Confirm ${schedule.name} entry'),
    );
    // Enlarged text leaves the name too little room beside the button.
    final sideButton = MediaQuery.textScalerOf(context).scale(16) <= 20;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: CategoryAvatar(
          colorArgb: category?.colorArgb ?? CategoryOptions.neutralColor,
          iconKey: category?.iconKey ?? 'category',
        ),
        title: Text(schedule.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            amount,
            Text('Due ${DateFormat.yMMMd().format(schedule.nextDate!)}'),
            if (!sideButton) confirm,
          ],
        ),
        trailing: sideButton ? confirm : null,
        onTap: open,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedules = ref.watch(schedulesProvider(profile.id));
    if (schedules.hasError) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TextButton(
          onPressed: () => ref.invalidate(schedulesProvider(profile.id)),
          child: const Text('Could not load due entries. Retry'),
        ),
      );
    }
    final today = ref.watch(todayProvider);
    final due = [
      for (final schedule in schedules.value ?? const <TransactionSchedule>[])
        if (!schedule.automatic && schedule.isDue(today)) schedule,
    ]..sort((a, b) => a.nextDate!.compareTo(b.nextDate!));
    if (due.isEmpty) return const SizedBox.shrink();
    final entries = due.fold(
      0,
      (sum, schedule) => sum + schedule.dueCount(today),
    );
    final categories = {
      for (final category
          in ref.watch(categoriesProvider(profile.id)).value ??
              const <TransactionCategory>[])
        category.id: category,
    };
    // The top padding belongs here, so that no due entries take no space.
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        key: const Key('due-entries'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Due entries (${due.length})',
            action: TextButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => SchedulesPage(profile: profile),
                ),
              ),
              child: const Text(
                'View all',
                semanticsLabel: 'View all schedules',
              ),
            ),
          ),
          for (final (index, schedule) in due.take(_maxShown).indexed) ...[
            if (index > 0) const SizedBox(height: 8),
            _entry(context, schedule, categories[schedule.categoryId]),
          ],
          // The button's touch target supplies the space above it.
          if (entries > 1)
            TextButton(
              onPressed: () => showAdaptiveForm<void>(
                context: context,
                builder: (_) =>
                    DueEntriesDialog(profile: profile, schedules: due),
              ),
              child: const Text('Confirm or skip all'),
            ),
        ],
      ),
    );
  }
}
