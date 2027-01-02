import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/amount_placement.dart';
import '../../profiles/presentation/profile_money.dart';
import '../../../core/widgets/section_header.dart';
import '../../../app/providers.dart';
import '../../../app/today_provider.dart';
import '../../../app/theme/app_colors.dart';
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
    DateTime today,
  ) {
    final theme = Theme.of(context);
    final semantic = theme.extension<AppSemanticColors>()!;
    final color = schedule.type.foregroundColor(semantic);
    final categoryColor = category?.colorArgb ?? CategoryOptions.neutralColor;
    final formattedAmount = formatProfileMoney(
      context,
      profile,
      schedule.amountMinor,
    );
    final amountText = '${schedule.type.amountSign}$formattedAmount';
    final amount = Text(
      amountText,
      style: theme.textTheme.titleMedium?.copyWith(color: color),
    );
    final due = schedule.nextDate!;
    final format = due.year == today.year
        ? DateFormat.MMMd()
        : DateFormat.yMMMd();
    final date = Text(
      context.l10n.dueOn(format.format(due)),
      textAlign: TextAlign.right,
      style: theme.textTheme.labelSmall,
    );
    final sideAmount = fitsAmountBeside(context, amountText);
    // Laid out as a transaction row; tapping it confirms the entry.
    return Card(
      margin: EdgeInsets.zero,
      color: CategoryAvatar.rowTint(theme.colorScheme, categoryColor),
      child: MergeSemantics(
        child: Semantics(
          hint: context.l10n.confirmNamed(schedule.name),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            minTileHeight: 72,
            leading: CategoryAvatar(
              colorArgb: categoryColor,
              iconKey: category?.iconKey ?? 'category',
            ),
            title: Text(schedule.name),
            subtitle: sideAmount
                ? null
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [amount, date],
                  ),
            trailing: sideAmount
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [amount, date],
                  )
                : null,
            onTap: () => showAdaptiveForm<void>(
              context: context,
              builder: (_) =>
                  ConfirmEntryDialog(profile: profile, schedule: schedule),
            ),
          ),
        ),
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
          child: Text(context.l10n.dueRetry),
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
            title: context.l10n.dueCount(due.length),
            action: TextButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => SchedulesPage(profile: profile),
                ),
              ),
              child: Text(
                context.l10n.viewAll,
                semanticsLabel: context.l10n.viewAllSchedules,
              ),
            ),
          ),
          for (final (index, schedule) in due.take(_maxShown).indexed) ...[
            if (index > 0) const SizedBox(height: 8),
            _entry(context, schedule, categories[schedule.categoryId], today),
          ],
          // The button's touch target supplies the space above it.
          if (entries > 1)
            TextButton(
              onPressed: () => showAdaptiveForm<void>(
                context: context,
                builder: (_) =>
                    DueEntriesDialog(profile: profile, schedules: due),
              ),
              child: Text(context.l10n.confirmOrSkipAll),
            ),
        ],
      ),
    );
  }
}
