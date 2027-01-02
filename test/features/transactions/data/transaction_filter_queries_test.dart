import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:expense_tracker_app/core/database/app_database.dart';
import 'package:expense_tracker_app/features/transactions/data/local_transaction_repository.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/domain/transaction_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late LocalTransactionRepository repository;

  Future<void> add(
    String id,
    int minor, {
    String profile = 'a',
    String category = 'food',
    TransactionType type = TransactionType.expense,
    String notes = '',
    DateTime? at,
    bool paidFromSavings = false,
  }) => repository.save(
    FinancialTransaction(
      id: id,
      profileId: profile,
      notes: notes,
      amountMinor: minor,
      type: type,
      categoryId: category,
      occurredAt: at ?? DateTime.utc(2026, 10, 14, 12),
      paidFromSavings: paidFromSavings,
    ),
  );

  Future<List<String>> ids(
    TransactionFilter filter, {
    TransactionSort sort = TransactionSort.newestFirst,
    String profile = 'a',
  }) async => [
    for (final t
        in (await repository.watchPage(profile, filter, sort: sort).first)
            .items)
      t.id,
  ];

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = LocalTransactionRepository(database);
    for (final profile in ['a', 'b']) {
      await database
          .into(database.profiles)
          .insert(
            ProfilesCompanion.insert(
              profileId: profile,
              name: profile,
              currencyCode: 'USD',
              currencyScale: 2,
              createdAt: 0,
              updatedAt: 0,
            ),
          );
      for (final (id, name, type) in [
        ('food', 'Food', 'expense'),
        ('rent', 'Rent', 'expense'),
        ('pay', 'Salary', 'income'),
        ('save', 'Goals', 'savings'),
      ]) {
        await database
            .into(database.categories)
            .insert(
              CategoriesCompanion.insert(
                profileId: profile,
                categoryId: id,
                name: name,
                type: type,
                createdAt: 0,
                updatedAt: 0,
                defaultBudgetBucket: Value(type == 'expense' ? 'needs' : null),
              ),
            );
      }
    }
  });

  tearDown(() => database.close());

  test(
    'Filters by range, type and categories with profile isolation',
    () async {
      await add('old', 100, at: DateTime(2026, 9, 30, 23));
      await add('food', 200, at: DateTime(2026, 10, 5));
      await add('rent', 300, category: 'rent', at: DateTime(2026, 10, 6));
      await add(
        'pay',
        900,
        category: 'pay',
        type: TransactionType.income,
        at: DateTime(2026, 10, 7),
      );
      await add('other', 700, profile: 'b', at: DateTime(2026, 10, 5));

      final october = TransactionFilter.month(DateTime(2026, 10, 20));
      expect(await ids(october), ['pay', 'rent', 'food']);
      expect(await ids(TransactionFilter()), ['pay', 'rent', 'food', 'old']);
      expect(await ids(october, sort: TransactionSort.oldestFirst), [
        'food',
        'rent',
        'pay',
      ]);
      expect(await ids(october.withType(TransactionType.expense)), [
        'rent',
        'food',
      ]);
      expect(await ids(october.withCategories({'rent', 'pay'})), [
        'pay',
        'rent',
      ]);
      expect(await ids(TransactionFilter(), profile: 'b'), ['other']);
    },
  );

  test('End bound is exclusive and soft-deleted rows are hidden', () async {
    await add('edge', 100, at: DateTime(2026, 11));
    await add('gone', 100, at: DateTime(2026, 10, 2));
    await repository.delete(profileId: 'a', transactionId: 'gone');
    expect(await ids(TransactionFilter.month(DateTime(2026, 10))), isEmpty);
    expect(await ids(TransactionFilter.month(DateTime(2026, 11))), ['edge']);
  });

  test('Search matches notes, category name and amount', () async {
    await add('a', 1250, notes: 'Team LUNCH');
    await add('b', 99, category: 'rent', notes: 'x');
    await add('c', 500000, category: 'pay', type: TransactionType.income);
    final base = TransactionFilter();
    expect(await ids(base.withQuery('lunch')), ['a']);
    expect(await ids(base.withQuery('RENT')), ['b']);
    expect(await ids(base.withQuery('12.50')), ['a']);
    expect(await ids(base.withQuery(r'$5,000.00')), ['c']);
    expect(await ids(base.withQuery('0.99')), ['b']);
    expect(await ids(base.withQuery('100%')), isEmpty);
    expect(await ids(base.withQuery('_')), isEmpty);
  });

  test('Amount search accepts a comma or dot as the decimal', () async {
    await add('small', 1250);
    await add('large', 125000);
    await add('million', 125000000);
    final base = TransactionFilter();
    Future<Set<String>> found(String query) async =>
        (await ids(base.withQuery(query))).toSet();
    expect(await found('12,50'), {'small'});
    expect(await found('12,'), {'small'});
    for (final query in ['1,250.00', '1.250,00', '1 250,00']) {
      expect(await found(query), {'large'}, reason: query);
    }
    for (final query in ['1,250', '1.250']) {
      expect(await found(query), {'large', 'million'}, reason: query);
    }
    for (final query in ['1,250,000', '1.250.000', '1,250,000.00']) {
      expect(await found(query), {'million'}, reason: query);
    }
    expect(await found(','), isEmpty);
  });

  test('Amount search reads local digits and separators', () async {
    await add('small', 1250);
    await add('large', 125000);
    final base = TransactionFilter();
    for (final query in ['١٢٫٥٠', '۱۲٫۵', '१२.५०']) {
      expect(await ids(base.withQuery(query)), ['small'], reason: query);
    }
    expect(await ids(base.withQuery('١٬٢٥٠٫٠٠')), ['large']);
  });

  test('Ambiguous amount search also matches three-decimal amounts', () async {
    await (database.update(database.profiles)
          ..where((row) => row.profileId.equals('a')))
        .write(const ProfilesCompanion(currencyScale: Value(3)));
    await add('decimal', 1250);
    await add('grouped', 1250000);
    expect((await ids(TransactionFilter(query: '1,250'))).toSet(), {
      'decimal',
      'grouped',
    });
  });

  test('Search ignores the case of accented letters', () async {
    await (database.update(database.categories)
          ..where((row) => row.categoryId.equals('rent')))
        .write(const CategoriesCompanion(name: Value('ÉCOLE À PARIS')));
    await add('note', 100, notes: 'Éclair');
    await add('category', 200, category: 'rent');
    final base = TransactionFilter();
    for (final query in ['éclair', 'ÉCLAIR']) {
      expect(await ids(base.withQuery(query)), ['note'], reason: query);
    }
    expect(await ids(base.withQuery('école à')), ['category']);
    expect(await ids(base.withQuery('eclair')), isEmpty);
  });

  test('Pages with hasMore and unlimited reads', () async {
    for (var i = 0; i < 25; i++) {
      await add('t$i', 100 + i, at: DateTime.utc(2026, 1, 1, i));
    }
    final page = await repository
        .watchPage('a', TransactionFilter(), limit: 10)
        .first;
    expect(page.items, hasLength(10));
    expect(page.hasMore, isTrue);
    expect(page.items.first.id, 't24');
    final exact = await repository
        .watchPage('a', TransactionFilter(), limit: 25)
        .first;
    expect(exact.items, hasLength(25));
    expect(exact.hasMore, isFalse);
    final all = await repository.watchPage('a', TransactionFilter()).first;
    expect(all.items, hasLength(25));
    expect(
      () => repository.watchPage('a', TransactionFilter(), limit: 0),
      throwsArgumentError,
    );
  });

  test('Totals are exact and do not overflow near the integer limit', () async {
    const big = 4611686018427387000;
    await add('x', big);
    await add('y', big, category: 'rent');
    await add('z', 5, category: 'pay', type: TransactionType.income);
    final totals = await repository.watchTotals('a', TransactionFilter()).first;
    expect(totals.expense, BigInt.from(big) * BigInt.two);
    expect(totals.income, BigInt.from(5));
    expect(totals.expenseCount, 2);
    expect(totals.count, 3);
    expect(totals.savings, BigInt.zero);
  });

  test('Spending from savings is exact in totals and savings left', () async {
    const big = 4611686018427387000;
    const save = TransactionType.savings;
    await add('saved', 5000, category: 'save', type: save);
    await add('pay', 900, category: 'pay', type: TransactionType.income);
    await add('normal', 100);
    await add('x', big, paidFromSavings: true);
    await add('y', big, category: 'rent', paidFromSavings: true);
    await add('gone', 7, paidFromSavings: true);
    await repository.delete(profileId: 'a', transactionId: 'gone');
    await add('other', 3, profile: 'b', paidFromSavings: true);

    final totals = await repository.watchTotals('a', TransactionFilter()).first;
    final fromSavings = BigInt.from(big) * BigInt.two;
    expect(totals.expense, fromSavings + BigInt.from(100));
    expect(totals.expenseFromSavings, fromSavings);
    expect(totals.remaining, BigInt.from(900 - 100 - 5000));
    expect(totals.savingsLeft, BigInt.from(5000) - fromSavings);

    final months = await repository
        .watchPeriodTotals(
          'a',
          TransactionFilter.month(DateTime(2026, 10)),
          PeriodGranularity.month,
        )
        .first;
    expect(months.single.totals.expenseFromSavings, fromSavings);

    final rows =
        (await repository.watchPage('a', TransactionFilter()).first).items;
    expect(
      rows.where((row) => row.paidFromSavings).map((row) => row.id),
      unorderedEquals(['x', 'y']),
    );
    await add('x', 1);
    final edited = await repository.watchTotals('a', TransactionFilter()).first;
    expect(edited.expenseFromSavings, BigInt.from(big));
  });

  test('Period totals keep income and savings by period and profile', () async {
    const income = TransactionType.income;
    const save = TransactionType.savings;
    await add(
      'p1',
      900,
      category: 'pay',
      type: income,
      at: DateTime(2026, 10, 2),
    );
    await add(
      's1',
      300,
      category: 'save',
      type: save,
      at: DateTime(2026, 10, 3),
    );
    await add(
      'p2',
      700,
      category: 'pay',
      type: income,
      at: DateTime(2026, 11, 2),
    );
    await add(
      'other',
      5,
      profile: 'b',
      category: 'pay',
      type: income,
      at: DateTime(2026, 10, 2),
    );

    final months = await repository
        .watchPeriodTotals(
          'a',
          TransactionFilter(start: DateTime(2026, 10), end: DateTime(2026, 12)),
          PeriodGranularity.month,
        )
        .first;
    expect(months.map((p) => p.totals.income), [
      BigInt.from(900),
      BigInt.from(700),
    ]);
    expect(months.map((p) => p.totals.savings), [
      BigInt.from(300),
      BigInt.zero,
    ]);
  });

  test('Period totals bucket by local day, week and month', () async {
    await add('d1', 100, at: DateTime(2026, 10, 5, 0, 30));
    await add('d2', 200, at: DateTime(2026, 10, 5, 23, 30));
    await add('d3', 400, at: DateTime(2026, 10, 7));
    await add('m', 800, at: DateTime(2026, 11, 2));
    final october = TransactionFilter.month(DateTime(2026, 10));

    final days = await repository
        .watchPeriodTotals('a', october, PeriodGranularity.day)
        .first;
    expect(days, hasLength(31));
    expect(days[4].totals.expense, BigInt.from(300));
    expect(days[6].totals.expense, BigInt.from(400));
    expect(days[5].totals.count, 0);

    final weeks = await repository
        .watchPeriodTotals('a', october, PeriodGranularity.week)
        .first;
    expect(weeks.first.start, DateTime(2026, 9, 28));
    expect(weeks[1].totals.expense, BigInt.from(700));

    // Months without entries stay, so a year always has 12 points.
    final year = await repository
        .watchPeriodTotals(
          'a',
          TransactionFilter(start: DateTime(2026), end: DateTime(2027)),
          PeriodGranularity.month,
        )
        .first;
    expect(year.map((p) => p.start), [
      for (var month = 1; month <= 12; month++) DateTime(2026, month),
    ]);
    expect(year.map((p) => p.totals.expense.toInt()), [
      ...List.filled(9, 0),
      700,
      800,
      0,
    ]);

    expect(
      await repository
          .watchPeriodTotals(
            'a',
            TransactionFilter(start: DateTime(2025), end: DateTime(2026)),
            PeriodGranularity.month,
          )
          .first,
      isEmpty,
    );
    expect(
      () => repository.watchPeriodTotals(
        'a',
        TransactionFilter(),
        PeriodGranularity.month,
      ),
      throwsArgumentError,
    );
  });

  test(
    'Period totals re-emit when an amount changes and cap periods',
    () async {
      await add('x', 100, at: DateTime(2026, 10, 5));
      final stream = repository.watchPeriodTotals(
        'a',
        TransactionFilter.month(DateTime(2026, 10)),
        PeriodGranularity.month,
      );
      final expectation = expectLater(
        stream.map((p) => p.single.totals.expense),
        emitsInOrder([BigInt.from(100), BigInt.from(250)]),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await add('x', 250, at: DateTime(2026, 10, 5));
      await expectation;

      expect(
        () => repository.watchPeriodTotals(
          'a',
          TransactionFilter(start: DateTime(2000), end: DateTime(2027)),
          PeriodGranularity.day,
        ),
        throwsArgumentError,
      );
    },
  );

  test('Trend loads across the whole range of selectable dates', () async {
    await add('old', 100, at: DateTime(1900, 1, 1, 12));
    await add('future', 200, at: DateTime(2199, 12, 31, 12));
    final range = (start: DateTime(1900), end: DateTime(2200));
    final periods = await repository
        .watchPeriodTotals(
          'a',
          TransactionFilter(start: range.start, end: range.end),
          PeriodGranularity.suggest(range.start, range.end),
        )
        .first;
    expect(periods, hasLength(300));
    expect(periods.first.start, DateTime(1900));
    expect(periods.first.totals.expense, BigInt.from(100));
    expect(periods.last.start, DateTime(2199));
    expect(periods.last.totals.expense, BigInt.from(200));
  });

  test(
    'Expense category aggregates preserve all filters and exact sums',
    () async {
      const big = 4611686018427387000;
      await add('a', big, notes: 'matched');
      await add('b', big, notes: 'matched');
      await add('c', big, notes: 'matched');
      await add('rent', 300, category: 'rent', notes: 'matched');
      await add('pay', 400, category: 'pay', type: TransactionType.income);
      await add('other', 700, profile: 'b');
      await add('gone', 800);
      await repository.delete(profileId: 'a', transactionId: 'gone');
      await add('old', 900, at: DateTime(2025));
      final filter = TransactionFilter.month(DateTime(2026, 10))
          .withQuery('matched');
      final sums = await repository
          .watchCategoryTotals('a', TransactionType.expense, filter)
          .first;
      expect(sums, {
        'food': BigInt.from(big) * BigInt.from(3),
        'rent': BigInt.from(300),
      });
      expect(
        await repository
            .watchCategoryTotals(
              'a',
              TransactionType.expense,
              filter.withCategories({'rent'}),
            )
            .first,
        {'rent': BigInt.from(300)},
      );
      expect(
        await repository
            .watchCategoryTotals(
              'a',
              TransactionType.expense,
              filter.withType(TransactionType.income),
            )
            .first,
        isEmpty,
      );
      expect(
        await repository
            .watchCategoryTotals(
              'b',
              TransactionType.expense,
              TransactionFilter(),
            )
            .first,
        {'food': BigInt.from(700)},
      );
    },
  );

  test('Category totals cover one type, profile and range', () async {
    await add('jan', 100, type: TransactionType.savings, category: 'save');
    await add('feb', 200, type: TransactionType.savings, category: 'save');
    await add('spent', 400);
    final all = await repository
        .watchCategoryTotals('a', TransactionType.savings, TransactionFilter())
        .first;
    expect(all, {'save': BigInt.from(300)});
    await repository.delete(profileId: 'a', transactionId: 'jan');
    expect(
      await repository
          .watchCategoryTotals(
            'a',
            TransactionType.savings,
            TransactionFilter(),
          )
          .first,
      {'save': BigInt.from(200)},
    );
    expect(
      await repository
          .watchCategoryTotals(
            'b',
            TransactionType.savings,
            TransactionFilter(),
          )
          .first,
      isEmpty,
    );
  });

  test('Category aggregates react to edits', () async {
    await add('x', 100);
    final result = expectLater(
      repository.watchCategoryTotals(
        'a',
        TransactionType.expense,
        TransactionFilter(),
      ),
      emitsInOrder([
        {'food': BigInt.from(100)},
        {'rent': BigInt.from(250)},
      ]),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await add('x', 250, category: 'rent');
    await result;
  });

  test('Aggregates handle 10000 rows without materializing history', () async {
    await database.batch((batch) {
      batch.insertAll(database.transactions, [
        for (var i = 0; i < 10000; i++)
          TransactionsCompanion.insert(
            profileId: 'a',
            transactionId: 'bulk-$i',
            amountMinor: 100,
            type: 'expense',
            categoryId: 'food',
            occurredAt: DateTime.utc(
              2026,
              i.isEven ? 1 : 2,
              2,
            ).millisecondsSinceEpoch,
            createdAt: 0,
            updatedAt: 0,
          ),
      ]);
    });
    final filter = TransactionFilter(
      start: DateTime(2026),
      end: DateTime(2026, 3),
    );
    final totals = await repository.watchTotals('a', filter).first;
    expect(totals.expense, BigInt.from(1000000));
    expect(
      await repository
          .watchCategoryTotals('a', TransactionType.expense, filter)
          .first,
      {'food': BigInt.from(1000000)},
    );
    final months = await repository
        .watchPeriodTotals('a', filter, PeriodGranularity.month)
        .first;
    expect(months.length, 2);
    expect(months.map((period) => period.totals.expense), [
      BigInt.from(500000),
      BigInt.from(500000),
    ]);
    final page = await repository.watchPage('a', filter, limit: 100).first;
    expect(page.items.length, 100);
    expect(page.hasMore, isTrue);
  });

  test('Filter validates its range and compares by value', () {
    expect(
      () => TransactionFilter(start: DateTime(2026, 2), end: DateTime(2026, 1)),
      throwsArgumentError,
    );
    expect(
      TransactionFilter(categoryIds: ['a', 'b']),
      TransactionFilter(categoryIds: ['b', 'a']),
    );
    expect(TransactionFilter(query: ' x '), TransactionFilter(query: 'x'));
    expect(
      PeriodGranularity.suggest(DateTime(2026, 1), DateTime(2026, 2)),
      PeriodGranularity.day,
    );
    expect(
      PeriodGranularity.suggest(DateTime(2026, 1), DateTime(2026, 5)),
      PeriodGranularity.week,
    );
    expect(
      PeriodGranularity.suggest(DateTime(2025, 1), DateTime(2026, 5)),
      PeriodGranularity.month,
    );
    expect(
      PeriodGranularity.suggest(DateTime(2016), DateTime(2026)),
      PeriodGranularity.month,
    );
    expect(
      PeriodGranularity.suggest(DateTime(2016), DateTime(2026, 1, 2)),
      PeriodGranularity.year,
    );
  });

  test(
    'Local date and time are stored and both month edges are included',
    () async {
      final first = DateTime(2026, 3);
      final last = DateTime(2026, 3, 31, 23, 59, 59);
      await add('before', 1, at: DateTime(2026, 2, 28, 23, 59, 59));
      await add('first', 10, at: first);
      await add('last', 100, at: last);
      await add('after', 1000, at: DateTime(2026, 4));
      final stored = {
        for (final row in await database.select(database.transactions).get())
          row.transactionId: row.occurredAt,
      };
      expect(stored['first'], DateTime.utc(2026, 3).millisecondsSinceEpoch);
      expect(
        stored['last'],
        DateTime.utc(2026, 3, 31, 23, 59, 59).millisecondsSinceEpoch,
      );
      final march = TransactionFilter().withRange(first, DateTime(2026, 4));
      expect(await ids(march), ['last', 'first']);
      final page = await repository.watchPage('a', march).first;
      expect(page.items.map((row) => row.occurredAt.toLocal()), [last, first]);
      final days = await repository
          .watchPeriodTotals('a', march, PeriodGranularity.day)
          .first;
      expect(days, hasLength(31));
      expect(days.first.totals.expense, BigInt.from(10));
      expect(days.last.totals.expense, BigInt.from(100));
    },
  );

  test('Equal timestamps are ordered by when they were added', () async {
    var clock = DateTime.utc(2026, 10, 14);
    repository = LocalTransactionRepository(database, now: () => clock);
    await add('b', 100);
    clock = clock.add(const Duration(seconds: 1));
    await add('a', 100);

    expect(await ids(TransactionFilter()), ['a', 'b']);
    expect(await ids(TransactionFilter(), sort: TransactionSort.oldestFirst), [
      'b',
      'a',
    ]);
  });
}
