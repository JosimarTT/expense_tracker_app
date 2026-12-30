import 'package:drift/native.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/core/database/app_database.dart';
import 'package:expense_tracker_app/dev/sample_data.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/transactions.dart';

void main() {
  final now = DateTime(2026, 7, 15, 12);

  Future<(ProviderContainer, AppDatabase)> open(
    DebugData data, [
    DateTime? at,
  ]) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(database)],
    );
    addTearDown(() async {
      container.dispose();
      await database.close();
    });
    await prepareDebugData(container, data, at ?? now);
    return (container, database);
  }

  Future<List<FinancialTransaction>> entries(
    ProviderContainer container,
    String profileId,
  ) => container.read(transactionRepositoryProvider).watchAll(profileId).first;

  test('rejects unknown names and lists the valid ones', () {
    expect(DebugData.parse('data'), DebugData.data);
    expect(
      () => DebugData.parse('sample'),
      throwsA(
        isA<ArgumentError>().having(
          (error) => error.message,
          'message',
          contains('empty, data'),
        ),
      ),
    );
  });

  test('empty removes existing data', () async {
    final (container, database) = await open(DebugData.data);
    await prepareDebugData(container, DebugData.empty, now);
    for (final table in database.allTables) {
      expect(await database.select(table).get(), isEmpty);
    }
  });

  test('reset rebuilds tables from an outdated schema', () async {
    final (container, database) = await open(DebugData.empty);
    await database.customStatement('ALTER TABLE profiles DROP COLUMN name');
    await database.customStatement('CREATE TABLE removed_table (id INTEGER)');

    await prepareDebugData(container, DebugData.data, now);

    expect(await database.select(database.profiles).get(), hasLength(2));
    final removed = await database
        .customSelect(
          "SELECT name FROM sqlite_master WHERE name = 'removed_table'",
        )
        .get();
    expect(removed, isEmpty);
    final foreignKeys = await database
        .customSelect('PRAGMA foreign_keys')
        .getSingle();
    expect(foreignKeys.read<int>('foreign_keys'), 1);
  });

  test('the same day gives the same data', () async {
    Future<List<Object>> read() async {
      final (container, database) = await open(DebugData.data);
      final profiles = await database.select(database.profiles).get();
      return [
        for (final profile in profiles)
          for (final entry in await entries(container, profile.profileId))
            (entry.occurredAt, entry.amountMinor, entry.notes),
      ];
    }

    expect(await read(), await read());
  });

  // The first minute of a year has almost no entries in its current month.
  for (final at in [now, DateTime(2027), DateTime(2028, 2, 29, 23, 59)]) {
    test('data at $at is valid and processes cleanly', () async {
      final (container, database) = await open(DebugData.data, at);
      expect(
        await database.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
      for (final profile in await database.select(database.profiles).get()) {
        final id = profile.profileId;
        await container
            .read(scheduleRepositoryProvider)
            .postDueAutomatic(id, at);
        await container
            .read(savingsRepositoryProvider)
            .recalculateUnusedMoney(id, at);
      }
    });
  }

  test('Personal covers schedules, categories, budgets and savings', () async {
    final (container, database) = await open(DebugData.data);
    final profiles = await container
        .read(profileRepositoryProvider)
        .watchProfiles()
        .first;
    expect(profiles.map((profile) => profile.currencyCode), ['USD', 'JPY']);
    final id = profiles.first.id;

    final schedules = {
      for (final schedule
          in await container
              .read(scheduleRepositoryProvider)
              .watchSchedules(id)
              .first)
        schedule.name: schedule,
    };
    expect(schedules['Phone plan']!.isDue(now), isTrue);
    expect(schedules['Phone plan']!.missedBefore(now), 0);
    expect(schedules['Cleaning service']!.missedBefore(now), 4);
    expect(schedules['Music streaming']!.automatic, isTrue);
    expect(schedules['Music streaming']!.isDue(now), isTrue);
    expect(schedules['Concert tickets']!.nextDate!.isAfter(now), isTrue);
    expect(schedules['Magazine']!.paused, isTrue);
    expect(schedules['Magazine']!.missedBefore(now), greaterThan(1));
    expect(schedules['Online course']!.nextDate, isNull);

    final all = await entries(container, id);
    expect(all.length, greaterThanOrEqualTo(10000));
    final categories = await container
        .read(categoryRepositoryProvider)
        .watchCategories(id)
        .first;
    final archived = categories.singleWhere((category) => category.isArchived);
    expect(all.where((entry) => entry.categoryId == archived.id), isNotEmpty);
    expect(
      all.map((entry) => entry.type).toSet(),
      TransactionType.values.toSet(),
    );
    expect(all.where((entry) => entry.savingsMonth != null), isNotEmpty);
    final savingMonths = {
      for (final entry in all)
        if (entry.type == TransactionType.savings && entry.savingsMonth == null)
          (entry.occurredAt.toLocal().year, entry.occurredAt.toLocal().month),
    };
    expect(savingMonths, hasLength(60));
    expect(all.where((entry) => entry.occurredAt.isAfter(now)), isEmpty);
    expect(all.first.occurredAt, now.toUtc());
    expect(
      all.last.occurredAt.isBefore(DateTime(2021, 9)),
      isTrue,
      reason: 'Covers 5 years.',
    );
    // 59 past months, 12 of them overspent.
    expect(all.where((entry) => entry.savingsMonth != null).length, 47);

    final budgets = await container
        .read(budgetRepositoryProvider)
        .watchBudgets(id)
        .first;
    expect(budgets, hasLength(58));
    final deleted = await (database.select(
      database.transactions,
    )..where((row) => row.deletedAt.isNotNull())).get();
    expect(deleted.where((row) => row.notes == 'Duplicate'), hasLength(3));
  });

  test('Edge cases has far dates, oversized totals and savings', () async {
    final (container, _) = await open(DebugData.data);
    final profiles = await container
        .read(profileRepositoryProvider)
        .watchProfiles()
        .first;
    final all = await entries(container, profiles.last.id);
    expect(all.first.occurredAt.toLocal().year, 2199);
    expect(all.last.occurredAt.toLocal().year, 1926);

    Iterable<FinancialTransaction> inMonth(int month) => all.where((entry) {
      final date = entry.occurredAt.toLocal();
      return date.year == 2026 && date.month == month;
    });
    final income = inMonth(5)
        .where((entry) => entry.type == TransactionType.income)
        .fold(
          BigInt.zero,
          (sum, entry) => sum + BigInt.from(entry.amountMinor),
        );
    expect(income, greaterThan(BigInt.from(9223372036854775807)));
    expect(inMonth(6).map((entry) => entry.type).toSet(), {
      TransactionType.expense,
      TransactionType.savings,
    });
    expect(
      inMonth(7).where((entry) => entry.type == TransactionType.savings),
      hasLength(2),
    );
  });

  test('has one open savings goal and one reached', () async {
    final (container, database) = await open(DebugData.data);
    final categories = (await database.select(database.categories).get())
        .where((category) => category.goalMinor != null)
        .toList();
    final saved = <String, int>{};
    for (final entry in await entries(container, categories.first.profileId)) {
      saved.update(
        entry.categoryId,
        (value) => value + entry.amountMinor,
        ifAbsent: () => entry.amountMinor,
      );
    }
    expect(
      {
        for (final category in categories)
          category.name: (
            saved[category.categoryId]! >= category.goalMinor!,
            category.goalDate != null,
          ),
      },
      {'Emergency fund': (false, true), 'Vacation': (true, false)},
    );
  });

  test('has one category within its monthly limit and one over', () async {
    final (container, database) = await open(DebugData.data);
    final categories = (await database.select(database.categories).get())
        .where((category) => category.monthlyLimitMinor != null)
        .toList();
    final spent = <String, int>{};
    for (final entry in await entries(container, categories.first.profileId)) {
      final date = entry.occurredAt.toLocal();
      if (date.year == now.year && date.month == now.month) {
        spent.update(
          entry.categoryId,
          (value) => value + entry.amountMinor,
          ifAbsent: () => entry.amountMinor,
        );
      }
    }
    expect(
      {
        for (final category in categories)
          category.name:
              (spent[category.categoryId] ?? 0) > category.monthlyLimitMinor!,
      },
      {'Utilities': false, 'Pets': true},
    );
  });
}
