import '../../../support/throws_problem.dart';

import 'package:expense_tracker_app/core/errors/user_error.dart';

import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:expense_tracker_app/core/database/app_database.dart';
import 'package:expense_tracker_app/features/transactions/data/local_transaction_repository.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/transactions.dart';

FinancialTransaction transaction({
  String profileId = 'a',
  String id = 'transaction',
  String categoryId = 'food',
  TransactionType type = TransactionType.expense,
  int amountMinor = 1250,
  DateTime? occurredAt,
}) => FinancialTransaction(
  id: id,
  profileId: profileId,
  notes: 'Lunch',
  amountMinor: amountMinor,
  type: type,
  categoryId: categoryId,
  occurredAt: occurredAt ?? DateTime.utc(2026, 10, 14, 12),
);

void main() {
  late AppDatabase database;
  late LocalTransactionRepository repository;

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
      await database
          .into(database.categories)
          .insert(
            CategoriesCompanion.insert(
              profileId: profile,
              categoryId: 'food',
              name: 'Food',
              type: 'expense',
              createdAt: 0,
              updatedAt: 0,
            ),
          );
    }
  });

  tearDown(() => database.close());

  test('Persists exact minor units and UTC timestamps', () async {
    final original = transaction();
    await repository.save(original);
    final saved = (await repository.watchAll('a').first).single;
    expect(saved.amountMinor, 1250);
    expect(saved.notes, 'Lunch');
    expect(saved.occurredAt, original.occurredAt);
    expect(saved.occurredAt.isUtc, isTrue);
    final row = await database.select(database.transactions).getSingle();
    expect(row.isSynced, 0);
    expect(row.localRevision, 1);
  });

  test('Recent categories follow the last entry added by hand', () async {
    Future<void> category(
      String profileId,
      String id, [
      String type = 'expense',
    ]) => database
        .into(database.categories)
        .insert(
          CategoriesCompanion.insert(
            profileId: profileId,
            categoryId: id,
            name: id,
            type: type,
            createdAt: 0,
            updatedAt: 0,
          ),
        );
    for (final id in ['car', 'rent', 'old', 'gone']) {
      await category('a', id);
    }
    await category('a', 'salary', 'income');
    await category('b', 'car');
    var clock = DateTime.utc(2026, 10, 1);
    Future<void> add(
      String id,
      String categoryId, {
      String profileId = 'a',
      TransactionType type = TransactionType.expense,
      DateTime? occurredAt,
    }) {
      clock = clock.add(const Duration(minutes: 1));
      return LocalTransactionRepository(database, now: () => clock).save(
        transaction(
          profileId: profileId,
          id: id,
          categoryId: categoryId,
          type: type,
          occurredAt: occurredAt,
        ),
      );
    }

    final recent = StreamIterator(repository.watchRecentCategoryIds('a'));
    addTearDown(recent.cancel);
    Future<Map<TransactionType, String>> next() async {
      expect(await recent.moveNext(), isTrue);
      return recent.current;
    }

    expect(await next(), isEmpty);
    await add('1', 'food', occurredAt: DateTime.utc(2026, 12, 1));
    expect(await next(), {TransactionType.expense: 'food'});

    // Added later though dated earlier, and editing does not count as adding.
    await add('2', 'car', occurredAt: DateTime.utc(2026, 1, 1));
    await add('pay', 'salary', type: TransactionType.income);
    await add('1', 'food', occurredAt: DateTime.utc(2026, 12, 1));
    await add('other', 'car', profileId: 'b');
    await add('deleted', 'gone');
    await repository.delete(profileId: 'a', transactionId: 'deleted');
    await add('archived', 'old');
    await (database.update(database.categories)
          ..where((row) => row.categoryId.equals('old')))
        .write(const CategoriesCompanion(deletedAt: Value(1)));
    await add('posted', 'rent');
    await database.customStatement(
      "INSERT INTO transaction_schedules (profile_id, schedule_id, name, "
      "amount_minor, type, category_id, start_date, repeat_unit, "
      "repeat_interval, automatic, created_at, updated_at) VALUES "
      "('a', 's', 'Rent', 1, 'expense', 'rent', '2026-10-01', 'month', 1, 1, "
      '0, 0)',
    );
    await database
        .into(database.scheduleOccurrences)
        .insert(
          ScheduleOccurrencesCompanion.insert(
            profileId: 'a',
            scheduleId: 's',
            occurrenceIndex: 0,
            dueDate: '2026-10-01',
            transactionId: const Value('posted'),
            resolvedAt: 0,
          ),
        );
    // Automatic savings carry a month.
    await database.customStatement(
      "INSERT INTO transactions (profile_id, transaction_id, amount_minor, "
      "type, savings_month, category_id, occurred_at, created_at, updated_at) "
      "VALUES ('a', 'auto', 1, 'expense', '2026-09', 'rent', 0, "
      '${clock.millisecondsSinceEpoch + 1}, 0)',
    );

    expect(await repository.watchRecentCategoryIds('a').first, {
      TransactionType.expense: 'car',
      TransactionType.income: 'salary',
    });
  });

  test('Persists income through a matching income category', () async {
    await database
        .into(database.categories)
        .insert(
          CategoriesCompanion.insert(
            profileId: 'a',
            categoryId: 'salary',
            name: 'Salary',
            type: 'income',
            createdAt: 0,
            updatedAt: 0,
          ),
        );
    await repository.save(
      transaction(
        categoryId: 'salary',
        type: TransactionType.income,
        amountMinor: 500000,
      ),
    );
    final saved = (await repository.watchAll('a').first).single;
    expect(saved.type, TransactionType.income);
    expect(saved.amountMinor, 500000);
  });

  test('Accepts transactions without notes', () async {
    final entry = transaction();
    await repository.save(
      FinancialTransaction(
        id: entry.id,
        profileId: entry.profileId,
        amountMinor: entry.amountMinor,
        type: entry.type,
        categoryId: entry.categoryId,
        occurredAt: entry.occurredAt,
      ),
    );
    expect((await repository.watchAll('a').first).single.notes, isEmpty);
  });

  test(
    'Preserves integer precision beyond floating-point safe integers',
    () async {
      const amount = 9007199254740993;
      await repository.save(transaction(amountMinor: amount));
      expect((await repository.watchAll('a').first).single.amountMinor, amount);
    },
  );

  test('Isolates reads, updates and deletion for identical IDs', () async {
    await repository.save(transaction());
    await repository.save(transaction(profileId: 'b', amountMinor: 2500));
    await repository.save(transaction(amountMinor: 999));
    expect((await repository.watchAll('b').first).single.amountMinor, 2500);
    await repository.delete(profileId: 'a', transactionId: 'transaction');
    expect(await repository.watchAll('a').first, isEmpty);
    expect(await repository.watchAll('b').first, hasLength(1));
  });

  test('Local edits reset sync state and increment the revision', () async {
    await repository.save(transaction());
    final before = await database.select(database.transactions).getSingle();
    await database
        .update(database.transactions)
        .write(const TransactionsCompanion(isSynced: Value(1)));
    await repository.save(transaction(amountMinor: 1800));
    final after = await database.select(database.transactions).getSingle();
    expect(after.createdAt, before.createdAt);
    expect(after.localRevision, 2);
    expect(after.isSynced, 0);
    expect(after.amountMinor, 1800);
  });

  test('Deletion keeps a pending tombstone', () async {
    await repository.save(transaction());
    await database
        .update(database.transactions)
        .write(const TransactionsCompanion(isSynced: Value(1)));
    await repository.delete(profileId: 'a', transactionId: 'transaction');
    final row = await database.select(database.transactions).getSingle();
    expect(row.deletedAt, isNotNull);
    expect(row.localRevision, 2);
    expect(row.isSynced, 0);
    expect(await repository.watchAll('a').first, isEmpty);
  });

  test(
    'Explicit save restores a tombstone as a new pending revision',
    () async {
      await repository.save(transaction());
      final before = await database.select(database.transactions).getSingle();
      await repository.delete(profileId: 'a', transactionId: 'transaction');
      await repository.save(transaction(amountMinor: 2000));
      final restored = await database.select(database.transactions).getSingle();
      expect(restored.deletedAt, null);
      expect(restored.createdAt, before.createdAt);
      expect(restored.localRevision, 3);
      expect(restored.isSynced, 0);
      expect((await repository.watchAll('a').first).single.amountMinor, 2000);
    },
  );

  test('Rejects unknown deletes and blank profile identifiers', () async {
    await expectLater(
      repository.delete(profileId: 'a', transactionId: 'missing'),
      throwsProblem(Problem.transactionMissing),
    );
    expect(() => repository.watchAll(' '), throwsArgumentError);
  });

  test(
    'Rejects cross-profile categories and mismatched income types',
    () async {
      await database
          .into(database.categories)
          .insert(
            CategoriesCompanion.insert(
              profileId: 'b',
              categoryId: 'private',
              name: 'Private',
              type: 'expense',
              createdAt: 0,
              updatedAt: 0,
            ),
          );
      final foreignKeyError = throwsA(
        predicate<Object>(
          (error) => error.toString().contains('FOREIGN KEY constraint failed'),
        ),
      );
      await expectLater(
        repository.save(transaction(categoryId: 'private')),
        foreignKeyError,
      );
      await expectLater(
        repository.save(transaction(type: TransactionType.income)),
        foreignKeyError,
      );
    },
  );

  test('Watch stream emits changes in descending occurrence order', () async {
    final changes = StreamIterator(repository.watchAll('a'));
    addTearDown(changes.cancel);
    expect(await changes.moveNext(), isTrue);
    expect(changes.current, isEmpty);
    await repository.save(transaction());
    expect(await changes.moveNext(), isTrue);
    expect(changes.current.single.id, 'transaction');
  });

  test('Orders transactions by occurrence rather than write time', () async {
    await repository.save(
      transaction(id: 'new', occurredAt: DateTime.utc(2026, 11)),
    );
    await repository.save(
      transaction(id: 'old', occurredAt: DateTime.utc(2026, 10)),
    );
    expect((await repository.watchAll('a').first).map((row) => row.id), [
      'new',
      'old',
    ]);
  });

  test('Domain rejects invalid amounts and blank transaction identifiers', () {
    expect(
      () => transaction(amountMinor: 0),
      throwsProblem(Problem.amountNotPositive),
    );
    expect(
      () => transaction(amountMinor: -1),
      throwsProblem(Problem.amountNotPositive),
    );
    expect(() => transaction(id: ' '), throwsArgumentError);
  });
}
