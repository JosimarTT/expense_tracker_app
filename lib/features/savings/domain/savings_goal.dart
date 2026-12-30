import '../../../core/dates/calendar_date.dart';
import '../../profiles/domain/category.dart';

/// One savings category's progress towards its goal.
class SavingsGoalProgress {
  const SavingsGoalProgress({
    required this.category,
    required this.goalMinor,
    required this.savedMinor,
    this.datePassed = false,
    this.neededMinor,
    this.monthsLeft,
  });

  final TransactionCategory category;
  final int goalMinor;
  final BigInt savedMinor;

  /// The target date is before today and the goal is not reached.
  final bool datePassed;

  /// What to save in each of the [monthsLeft] to reach the goal in time; null
  /// without a target date, once reached, and after the date.
  final BigInt? neededMinor;

  /// Calendar months from this one through the target month.
  final int? monthsLeft;

  /// What is still missing; zero or negative once reached.
  BigInt get leftMinor => BigInt.from(goalMinor) - savedMinor;
  bool get isReached => leftMinor <= BigInt.zero;
  double get progress => (savedMinor / BigInt.from(goalMinor)).clamp(0, 1);
}

/// The goals of the active categories, sorted by category name. [saved] holds
/// each category's savings over all dates, [savedBefore] those before the month
/// of [today], so that this month's deposits do not lower the monthly amount.
List<SavingsGoalProgress> savingsGoalProgress({
  required Iterable<TransactionCategory> categories,
  required Map<String, BigInt> saved,
  required Map<String, BigInt> savedBefore,
  required DateTime today,
}) {
  SavingsGoalProgress progressOf(TransactionCategory category, int goal) {
    final total = saved[category.id] ?? BigInt.zero;
    final left = BigInt.from(goal) - total;
    final date = category.goalDate;
    var datePassed = false;
    BigInt? needed;
    int? months;
    if (date != null && left > BigInt.zero) {
      if (date.isBefore(calendarDate(today))) {
        datePassed = true;
      } else {
        months = (date.year - today.year) * 12 + date.month - today.month + 1;
        final count = BigInt.from(months);
        final open =
            BigInt.from(goal) - (savedBefore[category.id] ?? BigInt.zero);
        // Rounded up, so that the months add up to the whole goal.
        final share = (open + count - BigInt.one) ~/ count;
        needed = share < left ? share : left;
      }
    }
    return SavingsGoalProgress(
      category: category,
      goalMinor: goal,
      savedMinor: total,
      datePassed: datePassed,
      neededMinor: needed,
      monthsLeft: months,
    );
  }

  return [
    for (final category in categories)
      if (category.goalMinor case final goal? when !category.isArchived)
        progressOf(category, goal),
  ]..sort((a, b) {
    final byName = a.category.name.toLowerCase().compareTo(
      b.category.name.toLowerCase(),
    );
    return byName != 0 ? byName : a.category.id.compareTo(b.category.id);
  });
}
