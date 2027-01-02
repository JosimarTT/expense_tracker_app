import '../../../support/throws_problem.dart';

import 'package:expense_tracker_app/core/errors/user_error.dart';
import 'package:expense_tracker_app/features/budgets/domain/budget_rule.dart';
import 'package:flutter_test/flutter_test.dart';

BudgetRule rule(List<BudgetBucket> buckets) => BudgetRule(
  id: 'budget',
  profileId: 'profile',
  name: 'Monthly budget',
  month: DateTime(2026, 10),
  buckets: buckets,
);

BudgetBucket bucket(String id, int bps) =>
    BudgetBucket(id: id, name: id, allocationBps: bps);

void main() {
  test('Supports 50/30/20 and arbitrary labels', () {
    final standard = rule([
      bucket('Needs', 5000),
      bucket('Wants', 3000),
      bucket('Savings', 2000),
    ]);
    expect(standard.buckets.length, 3);

    final custom = rule([bucket('Essentials', 6500), bucket('Future', 3500)]);
    expect(custom.buckets.first.allocationBps, 6500);
  });

  test('Rejects percentages with decimals', () {
    expect(() => bucket('a', 6525), throwsProblem(Problem.percentWhole));
  });

  for (final total in [9900, 10100]) {
    test('Rejects allocations totaling $total instead of 10000', () {
      expect(
        () => rule([bucket('a', 5000), bucket('b', total - 5000)]),
        throwsProblem(Problem.percentTotal),
      );
    });
  }

  test('Rejects empty rules and duplicate buckets', () {
    expect(() => rule([]), throwsProblem(Problem.percentTotal));
    expect(
      () => rule([bucket('a', 5000), bucket('a', 5000)]),
      throwsArgumentError,
    );
  });

  test('Rejects invalid bucket percentages and blank identifiers', () {
    expect(() => bucket('a', -1), throwsProblem(Problem.percentRange));
    expect(() => bucket('a', 10001), throwsProblem(Problem.percentRange));
    expect(() => bucket(' ', 10000), throwsArgumentError);
  });

  test('Copies and protects buckets from mutation', () {
    final buckets = [bucket('a', 10000)];
    final budget = rule(buckets);
    buckets.clear();
    expect(budget.buckets, hasLength(1));
    expect(() => budget.buckets.clear(), throwsUnsupportedError);
  });

  test('Derives half-open local month bounds from any day of the month', () {
    final budget = BudgetRule(
      id: 'budget',
      profileId: 'profile',
      name: 'Monthly',
      month: DateTime(2026, 12, 18, 9),
      buckets: [bucket('a', 10000)],
    );
    expect(budget.month, DateTime(2026, 12));
    expect(budget.periodStart, DateTime(2026, 12).toUtc());
    expect(budget.periodEnd, DateTime(2027).toUtc());
  });

  test('Applies to another month without other changes', () {
    final october = rule([bucket('a', 6000), bucket('b', 4000)]);
    final january = october.inMonth(DateTime(2027, 1, 15));
    expect(january.month, DateTime(2027));
    expect(january.id, october.id);
    expect(january.profileId, october.profileId);
    expect(january.name, october.name);
    expect(january.buckets, october.buckets);
  });

  test('Recognizes only Needs/Wants/Savings buckets as standard', () {
    BudgetRule named(String last) => rule([
      bucket('needs', 5000),
      bucket('wants', 3000),
      bucket(last, 2000),
    ]);
    expect(named('savings').hasStandardBuckets, isTrue);
    expect(named('travel').hasStandardBuckets, isFalse);
    expect(rule([bucket('needs', 10000)]).hasStandardBuckets, isFalse);
  });
}
