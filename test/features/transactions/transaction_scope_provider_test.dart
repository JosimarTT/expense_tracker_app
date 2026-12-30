import 'package:clock/clock.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/domain/transaction_filter.dart';
import 'package:expense_tracker_app/features/transactions/presentation/transaction_scope_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_tracker_app/features/profiles/domain/category.dart';

void main() {
  test('Type and archived visibility clear only hidden selections', () async {
    const categories = [
      TransactionCategory(
        id: 'food',
        name: 'Food',
        type: TransactionType.expense,
        iconKey: 'grocery',
        colorArgb: 0xFF93B7E0,
        defaultBudgetBucket: 'needs',
      ),
      TransactionCategory(
        id: 'pay',
        name: 'Pay',
        type: TransactionType.income,
        iconKey: 'payments',
        colorArgb: 0xFFA3D3A8,
        defaultBudgetBucket: null,
      ),
      TransactionCategory(
        id: 'old',
        name: 'Old',
        type: TransactionType.expense,
        iconKey: 'category',
        colorArgb: 0xFFF9BE85,
        defaultBudgetBucket: 'needs',
        isArchived: true,
      ),
    ];
    final container = ProviderContainer(
      overrides: [
        categoriesProvider('a').overrideWith((ref) => Stream.value(categories)),
      ],
    );
    addTearDown(container.dispose);
    container.listen(categoriesProvider('a'), (_, _) {});
    await container.read(categoriesProvider('a').future);
    final notifier = container.read(transactionScopeProvider('a').notifier);
    notifier.setShowArchived(true);
    notifier.setCategories({'food', 'pay', 'old'});
    notifier.setType(TransactionType.expense);
    expect(container.read(transactionScopeProvider('a')).filter.categoryIds, {
      'food',
      'old',
    });
    notifier.setShowArchived(false);
    expect(container.read(transactionScopeProvider('a')).filter.categoryIds, {
      'food',
    });
    notifier.setType(TransactionType.income);
    expect(
      container.read(transactionScopeProvider('a')).filter.categoryIds,
      isEmpty,
    );
    notifier.setCategories({'pay'});
    notifier.setType(null);
    expect(container.read(transactionScopeProvider('a')).filter.categoryIds, {
      'pay',
    });
    expect(container.read(transactionScopeProvider('b')).showArchived, isFalse);
    notifier.setShowArchived(true);
    notifier.reset();
    expect(container.read(transactionScopeProvider('a')).showArchived, isFalse);
    expect(
      container.read(transactionScopeProvider('a')).filter.categoryIds,
      isEmpty,
    );
  });

  test('Date scope bounds: month, year and inclusive custom range', () {
    final month = DateScope.month(DateTime(2026, 2, 17));
    expect(month.start, DateTime(2026, 2));
    expect(month.end, DateTime(2026, 3));
    expect(month.year, 2026);
    final year = DateScope.year(2024);
    expect(year.start, DateTime(2024));
    expect(year.end, DateTime(2025));
    expect(year.year, 2024);
    expect(year.month, isNull);
    expect(year, DateScope.year(2024));
    expect(year, isNot(DateScope.year(2023)));
    // A range opens the year it ends in.
    expect(
      DateScope.custom(DateTime(2024, 12, 20), DateTime(2025, 1, 5)).year,
      2025,
    );
    final custom = DateScope.custom(
      DateTime(2026, 5, 9, 14),
      DateTime(2026, 5, 2),
    );
    expect(custom.start, DateTime(2026, 5, 2));
    expect(custom.end, DateTime(2026, 5, 10));
    expect(
      custom,
      DateScope.custom(DateTime(2026, 5, 2), DateTime(2026, 5, 9)),
    );
    expect(
      DateScope.custom(DateTime(2026, 12, 31), DateTime(2026, 12, 31)).end,
      DateTime(2027),
    );

    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(transactionScopeProvider('a').notifier);
    notifier.setDates(year);
    expect(container.read(transactionScopeProvider('a')).activeFilterCount, 1);
    expect(
      container.read(transactionScopeProvider('a')).rangedFilter,
      TransactionFilter(start: DateTime(2024), end: DateTime(2025)),
    );
    notifier.reset();
    expect(
      container.read(transactionScopeProvider('a')).dates.mode,
      DateRangeMode.month,
    );
  });

  test('Only a month other than the current one is kept fixed', () {
    final now = DateTime.now();
    expect(DateScope.month(now).chosenMonth, isNull);
    expect(DateScope.month(now).month, DateTime(now.year, now.month));
    for (final delta in [-1, 1]) {
      final other = DateTime(now.year, now.month + delta);
      expect(DateScope.month(other).chosenMonth, other);
      expect(DateScope.month(other).month, other);
    }
  });

  test('Only the current month moves when the date does', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    DateScope dates(String id) =>
        container.read(transactionScopeProvider(id)).dates;
    final january = Clock.fixed(DateTime(2026, 1, 31));
    final february = Clock.fixed(DateTime(2026, 2, 1));
    final fixed = {
      'earlier': DateScope.month(DateTime(2025, 11)),
      'year': DateScope.year(2024),
      'custom': DateScope.custom(DateTime(2026, 1, 1), DateTime(2026, 1, 31)),
    };
    withClock(january, () {
      for (final id in ['a', 'b']) {
        expect(dates(id).month, DateTime(2026, 1));
      }
      for (final MapEntry(:key, :value) in fixed.entries) {
        container.read(transactionScopeProvider(key).notifier).setDates(value);
      }
    });
    withClock(february, () {
      for (final id in ['a', 'b']) {
        expect(dates(id).month, DateTime(2026, 2));
      }
      for (final MapEntry(:key, :value) in fixed.entries) {
        expect(dates(key), value);
      }
      expect(dates('earlier').month, DateTime(2025, 11));
    });
  });

  test('Only the current year moves when the date does', () {
    late DateScope current, earlier;
    withClock(Clock.fixed(DateTime(2026, 12, 31)), () {
      current = DateScope.year(2026);
      earlier = DateScope.year(2025);
      expect((current.year, earlier.year), (2026, 2025));
    });
    withClock(Clock.fixed(DateTime(2027)), () {
      expect((current.year, earlier.year), (2027, 2025));
      expect(current.start, DateTime(2027));
    });
  });

  test('Scope is kept per profile and counts sheet choices only', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final a = container.read(transactionScopeProvider('a').notifier);
    expect(container.read(transactionScopeProvider('a')).activeFilterCount, 0);

    a.setType(TransactionType.income);
    a.setCategories({'x', 'y'});
    a.setSort(TransactionSort.oldestFirst);
    a.setQuery('coffee');
    final scope = container.read(transactionScopeProvider('a'));
    expect(scope.activeFilterCount, 4);
    expect(scope.filter.query, 'coffee');
    expect(container.read(transactionScopeProvider('b')).activeFilterCount, 0);

    a.reset();
    final reset = container.read(transactionScopeProvider('a'));
    expect(reset.activeFilterCount, 0);
    expect(reset.filter.query, 'coffee');
    expect(reset.sort, TransactionSort.newestFirst);
  });
}
