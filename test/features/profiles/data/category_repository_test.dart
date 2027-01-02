import '../../../support/throws_problem.dart';

import 'package:expense_tracker_app/core/errors/user_error.dart';
import 'package:expense_tracker_app/features/profiles/data/local_category_repository.dart';
import 'package:drift/native.dart';
import 'package:expense_tracker_app/core/ids/id_generator.dart';
import 'package:expense_tracker_app/features/schedules/data/local_schedule_repository.dart';
import 'package:expense_tracker_app/features/schedules/domain/transaction_schedule.dart';
import 'package:expense_tracker_app/core/database/app_database.dart'
    hide BudgetBucket, TransactionSchedule;
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/category_options.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/data/local_transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/transactions.dart';

import 'package:expense_tracker_app/features/profiles/domain/category.dart';

const profile = LocalProfile(
  id: 'a',
  name: 'Personal',
  currencyCode: 'USD',
  currencyScale: 2,
);

TransactionCategory category({
  String id = 'custom',
  String name = 'Coffee',
  TransactionType type = TransactionType.expense,
  String? bucket = 'wants',
  String icon = 'restaurant',
  int color = 0xFFF9BE85,
  int? limit,
}) => TransactionCategory(
  id: id,
  name: name,
  type: type,
  iconKey: icon,
  colorArgb: color,
  defaultBudgetBucket: type == TransactionType.expense ? bucket : null,
  monthlyLimitMinor: limit,
);

void main() {
  late AppDatabase db;
  late LocalCategoryRepository repository;
  late LocalTransactionRepository transactions;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repository = LocalCategoryRepository(db);
    transactions = LocalTransactionRepository(db);
    await LocalProfileRepository(db).create(profile);
  });

  tearDown(() => db.close());

  test('Savings categories support presentation fields without Needs/Wants classification', () async {
    final savings = TransactionCategory(
      id: 'savings-custom',
      name: 'Education fund',
      type: TransactionType.savings,
      iconKey: 'school',
      colorArgb: 0xFFA3D3A8,
      defaultBudgetBucket: null,
    );
    await repository.save('a', savings);
    final saved = (await repository.watchCategories('a').first).singleWhere(
      (row) => row.id == savings.id,
    );
    expect(saved.type, TransactionType.savings);
    expect(saved.defaultBudgetBucket, isNull);
    await expectLater(
      repository.save(
        'a',
        TransactionCategory(
          id: 'invalid',
          name: 'Savings',
          type: TransactionType.savings,
          iconKey: 'school',
          colorArgb: 0xFFA3D3A8,
          defaultBudgetBucket: 'needs',
        ),
      ),
      throwsArgumentError,
    );
    await expectLater(
      repository.save(
        'a',
        TransactionCategory(
          id: TransactionCategory.unusedMoneyId,
          name: 'Renamed',
          type: TransactionType.savings,
          iconKey: 'school',
          colorArgb: 0xFFA3D3A8,
          defaultBudgetBucket: null,
        ),
      ),
      throwsProblem(Problem.unusedMoneyManaged),
    );
  });
  test(
    'Permanent deletion purges deleted references only in the selected profile',
    () async {
      await LocalProfileRepository(db).create(
        const LocalProfile(
          id: 'b',
          name: 'Other',
          currencyCode: 'USD',
          currencyScale: 2,
        ),
      );
      for (final profileId in ['a', 'b']) {
        await repository.save(profileId, category());
        for (final id in ['first', 'second']) {
          await transactions.save(
            FinancialTransaction(
              id: id,
              profileId: profileId,
              amountMinor: 500,
              type: TransactionType.expense,
              categoryId: 'custom',
              occurredAt: DateTime.utc(2026, 10, 10),
            ),
          );
        }
      }
      await transactions.delete(profileId: 'a', transactionId: 'first');
      expect(
        await repository.canDelete(profileId: 'a', categoryId: 'custom'),
        isFalse,
      );
      await expectLater(
        repository.delete(profileId: 'a', categoryId: 'custom'),
        throwsProblem(Problem.categoryInUse),
      );
      expect(
        await (db.select(
          db.transactions,
        )..where((row) => row.profileId.equals('a'))).get(),
        hasLength(2),
      );
      await transactions.delete(profileId: 'a', transactionId: 'second');
      expect(
        await repository.canDelete(profileId: 'a', categoryId: 'custom'),
        isTrue,
      );
      await repository.setArchived(
        profileId: 'a',
        categoryId: 'custom',
        archived: true,
      );
      await repository.delete(profileId: 'a', categoryId: 'custom');
      expect(
        (await repository.watchCategories('a').first).where(
          (row) => row.id == 'custom',
        ),
        isEmpty,
      );
      expect(
        await (db.select(
          db.transactions,
        )..where((row) => row.profileId.equals('a'))).get(),
        isEmpty,
      );
      expect(await transactions.watchAll('b').first, hasLength(2));
      expect(
        (await repository.watchCategories('b').first).any(
          (row) => row.id == 'custom',
        ),
        isTrue,
      );
    },
  );

  TransactionSchedule schedule(
    String id, {
    String profileId = 'a',
    RepeatUnit repeatUnit = RepeatUnit.once,
    DateTime? endDate,
    bool automatic = false,
  }) => TransactionSchedule(
    id: id,
    profileId: profileId,
    name: id,
    amountMinor: 500,
    type: TransactionType.expense,
    categoryId: 'custom',
    startDate: DateTime(2026, 1, 1),
    endDate: endDate,
    repeatUnit: repeatUnit,
    automatic: automatic,
  );

  test(
    'Permanent deletion removes completed schedules and keeps moved entries',
    () async {
      final schedules = LocalScheduleRepository(db, UuidV7IdGenerator());
      await LocalProfileRepository(db).create(
        const LocalProfile(
          id: 'b',
          name: 'Other',
          currencyCode: 'USD',
          currencyScale: 2,
        ),
      );
      for (final profileId in ['a', 'b']) {
        await repository.save(profileId, category());
        await schedules.save(
          schedule('once', profileId: profileId, automatic: true),
        );
        await schedules.save(
          schedule(
            'ended',
            profileId: profileId,
            repeatUnit: RepeatUnit.month,
            endDate: DateTime(2026, 1, 31),
          ),
        );
        await schedules.postDueAutomatic(profileId, DateTime(2026, 3));
        await schedules.postOrSkip(
          profileId: profileId,
          scheduleId: 'ended',
          expectedIndex: 0,
          now: DateTime(2026, 3),
          skip: true,
        );
      }
      final posted = (await transactions.watchAll('a').first).single;
      await transactions.save(
        FinancialTransaction(
          id: posted.id,
          profileId: 'a',
          amountMinor: posted.amountMinor,
          type: posted.type,
          categoryId: 'dining',
          occurredAt: posted.occurredAt,
        ),
      );

      expect(
        await repository.canDelete(profileId: 'a', categoryId: 'custom'),
        isTrue,
      );
      await repository.delete(profileId: 'a', categoryId: 'custom');

      final rows = await db.select(db.transactionSchedules).get();
      expect(rows.map((row) => row.profileId), ['b', 'b']);
      final occurrences = await db.select(db.scheduleOccurrences).get();
      expect(occurrences.map((row) => row.profileId), ['b', 'b']);
      expect((await transactions.watchAll('a').first).single.id, posted.id);
    },
  );

  for (final paused in [false, true]) {
    test(
      'A ${paused ? 'paused' : 'running'} unfinished schedule blocks deletion',
      () async {
        final schedules = LocalScheduleRepository(db, UuidV7IdGenerator());
        await repository.save('a', category());
        await schedules.save(schedule('done'));
        await schedules.postOrSkip(
          profileId: 'a',
          scheduleId: 'done',
          expectedIndex: 0,
          now: DateTime(2026, 3),
          skip: true,
        );
        await schedules.save(schedule('open', repeatUnit: RepeatUnit.month));
        if (paused) {
          await schedules.setPaused(
            profileId: 'a',
            scheduleId: 'open',
            paused: true,
          );
        }

        expect(
          await repository.canDelete(profileId: 'a', categoryId: 'custom'),
          isFalse,
        );
        await expectLater(
          repository.delete(profileId: 'a', categoryId: 'custom'),
          throwsProblem(Problem.categoryInUse),
        );
        expect(await db.select(db.transactionSchedules).get(), hasLength(2));
        expect(await db.select(db.scheduleOccurrences).get(), hasLength(1));
      },
    );
  }

  test(
    'Failed permanent deletion rolls back cleanup of deleted dependents',
    () async {
      await repository.save('a', category());
      await transactions.save(
        FinancialTransaction(
          id: 'tx',
          profileId: 'a',
          amountMinor: 500,
          type: TransactionType.expense,
          categoryId: 'custom',
          occurredAt: DateTime.utc(2026, 10, 10),
        ),
      );
      await transactions.delete(profileId: 'a', transactionId: 'tx');
      await db.customStatement('''
      CREATE TRIGGER prevent_category_delete BEFORE DELETE ON categories
      BEGIN SELECT RAISE(ABORT, 'Test failure'); END
    ''');
      await expectLater(
        repository.delete(profileId: 'a', categoryId: 'custom'),
        throwsA(isA<Exception>()),
      );
      expect(await db.select(db.transactions).get(), hasLength(1));
      expect(
        (await repository.watchCategories('a').first).any(
          (row) => row.id == 'custom',
        ),
        isTrue,
      );
    },
  );

  test('Archive and restore preserve identity, mark revisions, and stay profile scoped', () async {
    await repository.save('a', category());
    await repository.setArchived(
      profileId: 'a',
      categoryId: 'custom',
      archived: true,
    );
    expect(
      await repository.canDelete(profileId: 'a', categoryId: 'custom'),
      isTrue,
    );
    await repository.save('a', category(name: 'Renamed'));
    expect(
      (await repository.watchCategories('a').first)
          .singleWhere((row) => row.id == 'custom')
          .isArchived,
      isTrue,
    );
    await repository.setArchived(
      profileId: 'a',
      categoryId: 'custom',
      archived: false,
    );
    final saved = (await repository.watchCategories('a').first).singleWhere(
      (row) => row.id == 'custom',
    );
    expect(saved.isArchived, isFalse);
    expect(saved.name, 'Renamed');
    final row = await (db.select(
      db.categories,
    )..where((row) => row.categoryId.equals('custom'))).getSingle();
    expect(row.localRevision, 4);
    expect(row.isSynced, 0);
    await expectLater(
      repository.setArchived(
        profileId: 'b',
        categoryId: 'custom',
        archived: true,
      ),
      throwsProblem(Problem.categoryMissing),
    );
    await repository.setArchived(
      profileId: 'a',
      categoryId: 'custom',
      archived: true,
    );
    await repository.delete(profileId: 'a', categoryId: 'custom');
    expect(
      (await repository.watchCategories('a').first).where(
        (row) => row.id == 'custom',
      ),
      isEmpty,
    );
  });

  test('Existing transactions retain archived categories when edited, new entries cannot use them', () async {
    await repository.save('a', category());
    FinancialTransaction transaction(String id, int amount) =>
        FinancialTransaction(
          id: id,
          profileId: 'a',
          amountMinor: amount,
          type: TransactionType.expense,
          categoryId: 'custom',
          occurredAt: DateTime.utc(2026, 10, 10),
        );
    await transactions.save(transaction('existing', 500));
    await repository.setArchived(
      profileId: 'a',
      categoryId: 'custom',
      archived: true,
    );
    await transactions.save(transaction('existing', 600));
    expect((await transactions.watchAll('a').first).single.amountMinor, 600);
    await expectLater(
      transactions.save(transaction('new', 500)),
      throwsProblem(Problem.categoryInactive),
    );
    expect(
      await repository.canDelete(profileId: 'a', categoryId: 'custom'),
      isFalse,
    );
  });

  test(
    'Edits and archives a category referenced by transactions across months',
    () async {
      await repository.save('a', category());
      for (final month in [10, 11]) {
        await transactions.save(
          FinancialTransaction(
            id: 'tx-$month',
            profileId: 'a',
            amountMinor: 500,
            type: TransactionType.expense,
            categoryId: 'custom',
            occurredAt: DateTime.utc(2026, month, 10),
          ),
        );
      }

      await repository.save(
        'a',
        category(
          name: 'Cafe',
          icon: 'grocery',
          color: 0xFFA3D3A8,
          bucket: 'needs',
        ),
      );
      final edited = (await repository.watchCategories('a').first).singleWhere(
        (item) => item.id == 'custom',
      );
      expect(edited.name, 'Cafe');
      expect(edited.iconKey, 'grocery');
      expect(edited.colorArgb, 0xFFA3D3A8);
      expect(edited.defaultBudgetBucket, 'needs');
      expect(edited.isArchived, isFalse);

      await expectLater(
        repository.save('a', category(type: TransactionType.income)),
        throwsProblem(Problem.categoryTypeLocked),
      );

      await expectLater(
        repository.delete(profileId: 'a', categoryId: 'custom'),
        throwsProblem(Problem.categoryInUse),
      );
      await repository.setArchived(
        profileId: 'a',
        categoryId: 'custom',
        archived: true,
      );
      final archived = (await repository.watchCategories('a').first)
          .singleWhere((item) => item.id == 'custom');
      expect(archived.name, 'Cafe');
      expect(archived.type, TransactionType.expense);
      expect(archived.isArchived, isTrue);
      final history = await transactions.watchAll('a').first;
      expect(history, hasLength(2));
      expect(history.every((row) => row.categoryId == 'custom'), isTrue);
    },
  );

  test(
    'Creates categories with validated type, budget default, icon and color',
    () async {
      await repository.save('a', category());
      await repository.save(
        'a',
        category(
          id: 'income',
          name: 'Bonus',
          type: TransactionType.income,
          bucket: null,
          icon: 'payments',
          color: 0xFFA3D3A8,
        ),
      );
      final categories = await repository.watchCategories('a').first;
      final coffee = categories.singleWhere((item) => item.id == 'custom');
      final bonus = categories.singleWhere((item) => item.id == 'income');
      expect(coffee.name, 'Coffee');
      expect(coffee.type, TransactionType.expense);
      expect(coffee.defaultBudgetBucket, 'wants');
      expect(coffee.iconKey, 'restaurant');
      expect(coffee.colorArgb, 0xFFF9BE85);
      expect(bonus.type, TransactionType.income);
      expect(bonus.defaultBudgetBucket, isNull);
    },
  );

  test(
    'Rejects unsupported icons, colors, classifications, and blank names',
    () async {
      await expectLater(
        repository.save('a', category(icon: 'not-a-material-icon')),
        throwsArgumentError,
      );
      await expectLater(
        repository.save('a', category(color: 0xFFFFFFFF)),
        throwsArgumentError,
      );
      await expectLater(
        repository.save('a', category(bucket: 'savings')),
        throwsArgumentError,
      );
      await expectLater(
        repository.save('a', category(name: ' ')),
        throwsArgumentError,
      );
      await expectLater(
        repository.save(
          'a',
          const TransactionCategory(
            id: 'bad_income',
            name: 'Bad income',
            type: TransactionType.income,
            iconKey: 'payments',
            colorArgb: 0xFFA3D3A8,
            defaultBudgetBucket: 'needs',
          ),
        ),
        throwsArgumentError,
      );
    },
  );

  test('Updates presentation fields for historical records without changing their IDs', () async {
    await repository.save('a', category());
    await transactions.save(
      FinancialTransaction(
        id: 'tx',
        profileId: 'a',
        notes: 'Morning coffee',
        amountMinor: 500,
        type: TransactionType.expense,
        categoryId: 'custom',
        occurredAt: DateTime.utc(2026, 10, 10),
      ),
    );
    await repository.save(
      'a',
      category(
        name: 'Cafe',
        icon: 'grocery',
        color: 0xFFA3D3A8,
        bucket: 'needs',
      ),
    );
    final saved = (await repository.watchCategories('a').first).singleWhere(
      (item) => item.id == 'custom',
    );
    final transaction = (await transactions.watchAll('a').first).single;
    expect(saved.name, 'Cafe');
    expect(saved.iconKey, 'grocery');
    expect(saved.colorArgb, 0xFFA3D3A8);
    expect(saved.defaultBudgetBucket, 'needs');
    expect(transaction.categoryId, 'custom');
    expect(transaction.notes, 'Morning coffee');
  });

  test(
    'Prevents changing transaction type after transaction history exists',
    () async {
      await repository.save('a', category());
      await transactions.save(
        FinancialTransaction(
          id: 'tx',
          profileId: 'a',
          amountMinor: 500,
          type: TransactionType.expense,
          categoryId: 'custom',
          occurredAt: DateTime.utc(2026, 10, 10),
        ),
      );
      await expectLater(
        repository.save(
          'a',
          category(type: TransactionType.income, bucket: null),
        ),
        throwsProblem(Problem.categoryTypeLocked),
      );
      expect(
        (await repository.watchCategories('a').first)
            .singleWhere((item) => item.id == 'custom')
            .type,
        TransactionType.expense,
      );
    },
  );

  test(
    'Archives referenced categories but permanently removes unused ones',
    () async {
      await repository.save('a', category());
      await transactions.save(
        FinancialTransaction(
          id: 'tx',
          profileId: 'a',
          amountMinor: 500,
          type: TransactionType.expense,
          categoryId: 'custom',
          occurredAt: DateTime.utc(2026, 10, 10),
        ),
      );
      await expectLater(
        repository.delete(profileId: 'a', categoryId: 'custom'),
        throwsProblem(Problem.categoryInUse),
      );
      await repository.setArchived(
        profileId: 'a',
        categoryId: 'custom',
        archived: true,
      );
      final archived = (await repository.watchCategories('a').first)
          .singleWhere((item) => item.id == 'custom');
      expect(archived.isArchived, isTrue);
      expect(
        (await transactions.watchAll('a').first).single.categoryId,
        'custom',
      );

      await repository.save('a', category(id: 'unused', name: 'Unused'));
      await repository.delete(profileId: 'a', categoryId: 'unused');
      expect(
        (await repository.watchCategories('a').first).where(
          (item) => item.id == 'unused',
        ),
        isEmpty,
      );
    },
  );

  test('Category operations are profile scoped', () async {
    await LocalProfileRepository(db).create(
      const LocalProfile(
        id: 'b',
        name: 'Other',
        currencyCode: 'USD',
        currencyScale: 2,
      ),
    );
    await repository.save('b', category());
    expect(
      (await repository.watchCategories('a').first).where(
        (item) => item.id == 'custom',
      ),
      isEmpty,
    );
    expect(
      (await repository.watchCategories('b').first)
          .singleWhere((item) => item.id == 'custom')
          .name,
      'Coffee',
    );
    expect(CategoryOptions.iconKeys, contains('restaurant'));
  });

  test('default categories use allowed icons and colors', () async {
    final rows = await db.select(db.categories).get();
    expect(rows, isNotEmpty);
    for (final row in rows) {
      expect(CategoryOptions.iconKeys, contains(row.iconKey));
      expect(CategoryOptions.colors, contains(row.colorArgb));
    }
    final colors = CategoryOptions.colors;
    expect(colors.toSet(), hasLength(12));
  });

  test('saves and clears a goal on savings categories only', () async {
    TransactionCategory goal({
      int? amount,
      DateTime? date,
      TransactionType type = TransactionType.savings,
    }) => TransactionCategory(
      id: 'trip',
      name: 'Trip',
      type: type,
      iconKey: 'flight',
      colorArgb: 0xFFA3D3A8,
      defaultBudgetBucket: null,
      goalMinor: amount,
      goalDate: date,
    );
    Future<(int?, DateTime?)> stored() async {
      final row = (await repository.watchCategories('a').first).singleWhere(
        (row) => row.id == 'trip',
      );
      return (row.goalMinor, row.goalDate);
    }

    final date = DateTime.utc(2027, 3, 5);
    await repository.save('a', goal(amount: 5000, date: date));
    expect(await stored(), (5000, date));
    await repository.save('a', goal());
    expect(await stored(), (null, null));

    for (final invalid in [
      goal(amount: 0),
      goal(amount: -1),
      goal(date: date),
      goal(amount: 100, type: TransactionType.income),
    ]) {
      await expectLater(repository.save('a', invalid), throwsArgumentError);
    }
    expect(await stored(), (null, null));
  });

  test('saves and clears a monthly limit on expense categories only', () async {
    Future<int?> stored() async => (await repository.watchCategories('a').first)
        .singleWhere((row) => row.id == 'custom')
        .monthlyLimitMinor;

    await repository.save('a', category(limit: 300000));
    expect(await stored(), 300000);
    await repository.save('a', category());
    expect(await stored(), isNull);

    for (final invalid in [
      category(limit: 0),
      category(limit: -1),
      category(type: TransactionType.income, limit: 100),
    ]) {
      await expectLater(repository.save('a', invalid), throwsArgumentError);
    }
    expect(await stored(), isNull);
  });
}
