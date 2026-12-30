import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:expense_tracker_app/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    for (final profile in ['a', 'b']) {
      await database.customStatement(
        'INSERT INTO profiles '
        '(profile_id, name, currency_code, currency_scale, created_at, updated_at) '
        "VALUES (?, ?, 'USD', 2, 0, 0)",
        [profile, profile],
      );
      await database.customStatement(
        'INSERT INTO budgets '
        '(profile_id, budget_id, name, month, created_at, updated_at) '
        "VALUES (?, 'budget', 'Monthly', '2026-10', 0, 0)",
        [profile],
      );
      await database.customStatement(
        'INSERT INTO categories '
        '(profile_id, category_id, name, type, created_at, updated_at) '
        "VALUES (?, 'food', 'Food', 'expense', 0, 0)",
        [profile],
      );
    }
  });

  tearDown(() => database.close());

  Future<void> addBucket(String profile, String bucket, int bps) =>
      database.customStatement(
        'INSERT INTO budget_buckets '
        '(profile_id, budget_id, bucket_id, name, allocation_bps, created_at, updated_at) '
        "VALUES (?, 'budget', ?, ?, ?, 0, 0)",
        [profile, bucket, bucket, bps],
      );

  Matcher constraintError(String constraint) => throwsA(
    predicate<Object>(
      (error) => error.toString().contains('$constraint constraint failed'),
    ),
  );

  test('Allows a goal date only on a savings category with a goal', () async {
    Future<void> add(String type, int? goal, String? date) =>
        database.customStatement(
          'INSERT INTO categories (profile_id, category_id, name, type, '
          'goal_minor, goal_date, created_at, updated_at) '
          "VALUES ('a', 'goal', 'Goal', ?, ?, ?, 0, 0)",
          [type, goal, date],
        );
    for (final (type, goal, date) in [
      ('savings', 0, null),
      ('expense', 100, null),
      ('savings', null, '2027-01-01'),
    ]) {
      await expectLater(add(type, goal, date), constraintError('CHECK'));
    }
    await add('savings', 100, '2027-01-01');
  });

  test('Enables foreign keys on every database connection', () async {
    final row = await database.customSelect('PRAGMA foreign_keys').getSingle();
    expect(row.read<int>('foreign_keys'), 1);
  });

  test('Rejects budget buckets without a budget in the same profile', () async {
    await database.customStatement(
      "DELETE FROM budgets WHERE profile_id = 'b'",
    );
    await expectLater(
      addBucket('b', 'needs', 10000),
      constraintError('FOREIGN KEY'),
    );
    await addBucket('a', 'needs', 10000);
  });

  test(
    'Rejects invalid percentages and sync flags at the SQL boundary',
    () async {
      await expectLater(addBucket('a', 'bad', 10001), constraintError('CHECK'));
      await expectLater(
        database.customStatement('UPDATE profiles SET is_synced = 2'),
        constraintError('CHECK'),
      );
    },
  );

  test('Only an expense can be paid from savings', () async {
    Future<void> insert(String type, int paid) => database.customStatement(
      'INSERT INTO transactions '
      '(profile_id, transaction_id, amount_minor, type, category_id, '
      'occurred_at, created_at, updated_at, paid_from_savings) '
      "VALUES ('a', 'tx', 1, '$type', 'food', 0, 0, 0, $paid)",
    );
    await expectLater(insert('income', 1), constraintError('CHECK'));
    await expectLater(insert('savings', 1), constraintError('CHECK'));
    await expectLater(insert('expense', 2), constraintError('CHECK'));
  });

  test('Rejects zero amounts even when domain validation is bypassed', () async {
    await expectLater(
      database.customStatement(
        'INSERT INTO transactions '
        '(profile_id, transaction_id, notes, amount_minor, type, category_id, '
        'occurred_at, created_at, updated_at) '
        "VALUES ('a', 'tx', '', 0, 'expense', 'food', 0, 0, 0)",
      ),
      constraintError('CHECK'),
    );
  });

  test(
    'Creates the complete initial schema and preserves data on reopen',
    () async {
      await database.close();
      final directory = await Directory.systemTemp.createTemp(
        'expense_initial_schema_',
      );
      final file = File(
        '${directory.path}${Platform.pathSeparator}expenses.sqlite',
      );
      var prior = AppDatabase.forTesting(NativeDatabase(file));
      try {
        await prior
            .into(prior.profiles)
            .insert(
              ProfilesCompanion.insert(
                profileId: 'profile',
                name: 'Personal',
                avatarKey: const Value('kuma'),
                currencyCode: 'USD',
                currencyScale: 2,
                createdAt: 0,
                updatedAt: 0,
              ),
            );
        expect(prior.schemaVersion, 1);
        expect(
          (await prior.customSelect('PRAGMA user_version').getSingle())
              .read<int>('user_version'),
          1,
        );
        final tables = await prior
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
            )
            .get();
        expect(tables.map((row) => row.read<String>('name')).toSet(), {
          'profiles',
          'categories',
          'transactions',
          'budgets',
          'budget_buckets',
          'transaction_schedules',
          'schedule_occurrences',
          'app_settings',
        });
        await prior.close();
        prior = AppDatabase.forTesting(NativeDatabase(file));
        expect(
          (await prior.select(prior.profiles).get()).single.name,
          'Personal',
        );
        expect(
          (await prior.select(prior.profiles).get()).single.avatarKey,
          'kuma',
        );
        expect(await prior.select(prior.categories).get(), isEmpty);
        expect(await prior.select(prior.transactions).get(), isEmpty);
        expect(await prior.select(prior.budgets).get(), isEmpty);
        expect(await prior.select(prior.transactionSchedules).get(), isEmpty);
        expect(await prior.select(prior.scheduleOccurrences).get(), isEmpty);
        expect(
          (await prior.customSelect('PRAGMA foreign_keys').getSingle())
              .read<int>('foreign_keys'),
          1,
        );
      } finally {
        await prior.close();
        await directory.delete(recursive: true);
      }
    },
  );
}
