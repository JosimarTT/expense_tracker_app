import 'package:expense_tracker_app/features/profiles/domain/category.dart';
import 'package:expense_tracker_app/features/savings/domain/savings_goal.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

TransactionCategory category(
  String name, {
  int? goal = 100000,
  DateTime? date,
  bool archived = false,
}) => TransactionCategory(
  id: name,
  name: name,
  type: TransactionType.savings,
  iconKey: 'work',
  colorArgb: 0xFFA3D3A8,
  defaultBudgetBucket: null,
  goalMinor: goal,
  goalDate: date,
  isArchived: archived,
);

void main() {
  final today = DateTime(2026, 11, 15);

  SavingsGoalProgress progress({
    int saved = 0,
    int? before,
    int goal = 100000,
    DateTime? date,
  }) => savingsGoalProgress(
    categories: [category('a', goal: goal, date: date)],
    saved: {'a': BigInt.from(saved)},
    savedBefore: {'a': BigInt.from(before ?? saved)},
    today: today,
  ).single;

  test('tells what is left, reached and extra', () {
    final open = progress(saved: 25000);
    expect(open.leftMinor, BigInt.from(75000));
    expect(open.isReached, isFalse);
    expect(open.progress, 0.25);
    expect(open.neededMinor, isNull);

    expect(progress(saved: 100000).isReached, isTrue);
    final extra = progress(saved: 120000, date: DateTime.utc(2027, 6, 30));
    expect(extra.leftMinor, BigInt.from(-20000));
    expect(extra.progress, 1);
    expect(extra.neededMinor, isNull);
  });

  test('spreads what is left over the months, rounding up', () {
    // November through January.
    final goal = progress(date: DateTime.utc(2027, 1, 1));
    expect(goal.monthsLeft, 3);
    expect(goal.neededMinor, BigInt.from(33334));
  });

  test('keeps the monthly amount after a deposit of this month', () {
    final date = DateTime.utc(2027, 2, 28);
    expect(progress(date: date).neededMinor, BigInt.from(25000));
    expect(
      progress(saved: 25000, before: 0, date: date).neededMinor,
      BigInt.from(25000),
    );
    // Never more than what is left.
    expect(
      progress(saved: 90000, before: 0, date: date).neededMinor,
      BigInt.from(10000),
    );
  });

  test('asks for the rest in the target month and reports a passed date', () {
    for (final date in [
      DateTime.utc(2026, 11, 15),
      DateTime.utc(2026, 11, 30),
    ]) {
      final goal = progress(saved: 40000, before: 30000, date: date);
      expect(goal.monthsLeft, 1);
      expect(goal.neededMinor, BigInt.from(60000));
      expect(goal.datePassed, isFalse);
    }
    final passed = progress(saved: 40000, date: DateTime.utc(2026, 11, 14));
    expect(passed.datePassed, isTrue);
    expect(passed.neededMinor, isNull);
    expect(
      progress(saved: 100000, date: DateTime.utc(2025, 1, 1)).datePassed,
      isFalse,
    );
  });

  test('lists active categories with a goal, by name, without overflow', () {
    final huge = BigInt.from(9223372036854775807) * BigInt.two;
    final goals = savingsGoalProgress(
      categories: [
        category('b'),
        category('none', goal: null),
        category('old', archived: true),
        category('A'),
      ],
      saved: {'b': huge},
      savedBefore: {},
      today: today,
    );
    expect(goals.map((goal) => goal.category.name), ['A', 'b']);
    expect(goals.first.savedMinor, BigInt.zero);
    expect(goals.last.savedMinor, huge);
    expect(goals.last.isReached, isTrue);
  });
}
