import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/today_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/section_header.dart';
import '../../profiles/domain/category.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/category_manager_page.dart';
import '../../profiles/presentation/profile_money.dart';
import '../../savings/domain/savings_goal.dart';
import '../../transactions/domain/financial_transaction.dart';
import 'monthly_budget_card.dart';

/// The Stats progress towards the savings goals, over all dates whatever scope
/// is viewed. Takes no space without goals.
class SavingsGoalsCard extends ConsumerWidget {
  const SavingsGoalsCard({
    required this.profile,
    required this.topGap,
    super.key,
  });

  final LocalProfile profile;

  /// Space above the section, taken only when there are goals.
  final double topGap;

  /// Whether [categories] have a goal to show.
  static bool hasGoals(Iterable<TransactionCategory> categories) =>
      categories.any((c) => c.goalMinor != null && !c.isArchived);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider(profile.id)).value ?? [];
    if (!hasGoals(categories)) {
      return const SizedBox.shrink();
    }
    final today = ref.watch(todayProvider);
    final all = (profileId: profile.id, before: null);
    final earlier = (
      profileId: profile.id,
      before: DateTime(today.year, today.month),
    );
    final saved = ref.watch(savingsByCategoryProvider(all));
    final savedBefore = ref.watch(savingsByCategoryProvider(earlier));
    if (saved.hasError || savedBefore.hasError) {
      return TextButton(
        onPressed: () {
          ref.invalidate(savingsByCategoryProvider(all));
          ref.invalidate(savingsByCategoryProvider(earlier));
        },
        child: Text(context.l10n.goalsLoadFailed),
      );
    }
    if (!saved.hasValue || !savedBefore.hasValue) {
      return const SizedBox.shrink();
    }
    final goals = savingsGoalProgress(
      categories: categories,
      saved: saved.requireValue,
      savedBefore: savedBefore.requireValue,
      today: today,
    );
    // The top padding belongs here, so that no goals take no space.
    return Padding(
      padding: EdgeInsets.only(top: topGap),
      child: Column(
        key: const Key('savings-goals'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: context.l10n.savingsGoals,
            action: TextButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => CategoryManagerPage(
                    profile: profile,
                    scrollTo: TransactionType.savings,
                  ),
                ),
              ),
              child: Text(
                context.l10n.manage,
                semanticsLabel: context.l10n.manageGoals,
              ),
            ),
          ),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(context.l10n.allTime),
                  for (final goal in goals) ...[
                    const SizedBox(height: 16),
                    _row(context, goal),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, SavingsGoalProgress goal) {
    String amount(BigInt minor) => formatProfileTotal(context, profile, minor);
    final left = goal.leftMinor;
    final date = switch (goal.category.goalDate) {
      final date? => DateFormat.yMMMd().format(date),
      null => null,
    };
    return BudgetBucketRow(
      title: goal.category.name,
      status: !goal.isReached
          ? context.l10n.toGo(amount(left))
          : left == BigInt.zero
          ? context.l10n.reached
          : context.l10n.extra(amount(-left)),
      detail: context.l10n.amountOf(
        amount(goal.savedMinor),
        amount(BigInt.from(goal.goalMinor)),
      ),
      note: goal.datePassed
          ? context.l10n.targetPassed(date!)
          : switch (goal.neededMinor) {
              null => null,
              final needed when goal.monthsLeft == 1 => context.l10n.saveBy(
                amount(needed),
                date!,
              ),
              final needed => context.l10n.saveMonthlyBy(amount(needed), date!),
            },
      value: goal.progress,
      barColor: Theme.of(context)
          .extension<AppSemanticColors>()!
          .onInfoContainer,
      semanticsLabel: context.l10n.savingsGoalOf(goal.category.name),
    );
  }
}
