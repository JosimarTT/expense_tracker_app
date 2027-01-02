import '../../../support/throws_problem.dart';

import 'package:expense_tracker_app/core/errors/user_error.dart';
import 'package:expense_tracker_app/features/profiles/data/local_category_repository.dart';
import 'package:drift/native.dart';
import 'package:expense_tracker_app/core/database/app_database.dart'
    hide BudgetBucket;
import 'package:expense_tracker_app/features/budgets/data/local_budget_repository.dart';
import 'package:expense_tracker_app/features/budgets/domain/budget_rule.dart';
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/transactions/data/local_transaction_repository.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> createProfile(AppDatabase db, String id) => LocalProfileRepository(
  db,
).create(LocalProfile(id: id, name: id, currencyCode: 'USD', currencyScale: 2));

BudgetRule budget(String profileId) => BudgetRule(
  id: 'budget',
  profileId: profileId,
  name: 'Monthly',
  month: DateTime(2026, 10),
  buckets: [
    BudgetBucket(id: 'needs', name: 'Needs', allocationBps: 5000),
    BudgetBucket(id: 'wants', name: 'Wants', allocationBps: 3000),
    BudgetBucket(id: 'savings', name: 'Savings', allocationBps: 2000),
  ],
);

Future<void> addTransaction(AppDatabase db, String profileId) =>
    LocalTransactionRepository(db).save(
      FinancialTransaction(
        id: 'transaction',
        profileId: profileId,
        notes: 'Groceries',
        amountMinor: 1000,
        type: TransactionType.expense,
        categoryId: 'groceries',
        occurredAt: DateTime.utc(2026, 10, 10),
      ),
    );

void main() {
  late AppDatabase db;
  late LocalProfileRepository repository;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repository = LocalProfileRepository(db);
    await createProfile(db, 'a');
    await createProfile(db, 'b');
  });

  tearDown(() => db.close());

  test(
    'Persists every avatar and defaults existing callers to Llama',
    () async {
      for (final avatar in ProfileAvatar.values) {
        await repository.create(
          LocalProfile(
            id: avatar.name,
            name: avatar.name,
            currencyCode: 'USD',
            currencyScale: 2,
            avatar: avatar,
          ),
        );
        final saved = (await repository.watchProfiles().first).singleWhere(
          (profile) => profile.id == avatar.name,
        );
        expect(saved.avatar, avatar);
      }
      expect(
        (await repository.watchProfiles().first)
            .singleWhere((profile) => profile.id == 'a')
            .avatar,
        ProfileAvatar.llama,
      );
      await expectLater(
        db.customStatement("UPDATE profiles SET avatar_key = 'unknown'"),
        throwsA(isA<Exception>()),
      );
    },
  );

  test(
    'Persists supported currencies with their required decimal precision',
    () async {
      for (final (code, scale) in [('PEN', 2), ('JPY', 0), ('KWD', 3)]) {
        await repository.create(
          LocalProfile(
            id: code,
            name: code,
            currencyCode: code,
            currencyScale: scale,
          ),
        );
        final saved = (await repository.watchProfiles().first).singleWhere(
          (profile) => profile.id == code,
        );
        expect(saved.currencyCode, code);
        expect(saved.currencyScale, scale);
      }
    },
  );

  test(
    'Rejects unsupported currencies and mismatched precision without writes',
    () async {
      for (final (code, scale) in [
        ('XXX', 2),
        ('JPY', 2),
        ('PEN', 0),
        ('KWD', 2),
      ]) {
        await expectLater(
          () => repository.create(
            LocalProfile(
              id: code,
              name: code,
              currencyCode: code,
              currencyScale: scale,
            ),
          ),
          throwsArgumentError,
        );
      }
      expect(await repository.watchProfiles().first, hasLength(2));
    },
  );

  test(
    'Permanently deletes all profile data without affecting other profiles',
    () async {
      final budgets = LocalBudgetRepository(db);
      await budgets.save(budget('a'));
      await budgets.save(budget('b'));
      await addTransaction(db, 'a');
      await addTransaction(db, 'b');

      await repository.deletePermanently('a');

      expect(await repository.watchProfiles().first, hasLength(1));
      expect((await repository.watchProfiles().first).single.id, 'b');
      expect(
        await LocalCategoryRepository(db).watchCategories('a').first,
        isEmpty,
      );
      expect(
        await LocalCategoryRepository(db).watchCategories('b').first,
        hasLength(12),
      );
      expect(
        await (db.select(
          db.transactions,
        )..where((row) => row.profileId.equals('a'))).get(),
        isEmpty,
      );
      expect(
        await (db.select(
          db.transactions,
        )..where((row) => row.profileId.equals('b'))).get(),
        hasLength(1),
      );
      expect(
        await (db.select(
          db.budgets,
        )..where((row) => row.profileId.equals('a'))).get(),
        isEmpty,
      );
      expect(
        await (db.select(
          db.budgetBuckets,
        )..where((row) => row.profileId.equals('a'))).get(),
        isEmpty,
      );
      expect(await budgets.watchBudgets('b').first, hasLength(1));
    },
  );

  test('Deletion is atomic when removing dependent data fails', () async {
    await LocalBudgetRepository(db).save(budget('a'));
    await addTransaction(db, 'a');
    await db.customStatement(
      "CREATE TRIGGER reject_transaction_delete BEFORE DELETE ON transactions "
      "WHEN OLD.profile_id = 'a' BEGIN SELECT RAISE(ABORT, 'test failure'); END",
    );

    await expectLater(
      repository.deletePermanently('a'),
      throwsA(isA<Exception>()),
    );

    expect(
      (await repository.watchProfiles().first).map((profile) => profile.id),
      contains('a'),
    );
    expect(
      await LocalCategoryRepository(db).watchCategories('a').first,
      hasLength(12),
    );
    expect(
      await (db.select(
        db.transactions,
      )..where((row) => row.profileId.equals('a'))).get(),
      hasLength(1),
    );
    expect(
      await LocalBudgetRepository(db).watchBudgets('a').first,
      hasLength(1),
    );
    expect(
      await (db.select(
        db.budgetBuckets,
      )..where((row) => row.profileId.equals('a'))).get(),
      hasLength(3),
    );
  });

  test(
    'Rejects blank and unknown profiles without affecting existing data',
    () async {
      expect(() => repository.deletePermanently(' '), throwsArgumentError);
      await expectLater(
        repository.deletePermanently('missing'),
        throwsProblem(Problem.profileMissing),
      );
      expect(await repository.watchProfiles().first, hasLength(2));
    },
  );

  test('Update changes only that profile and marks it for sync', () async {
    Future<List<Object?>> row(String id) async {
      final saved = await (db.select(
        db.profiles,
      )..where((row) => row.profileId.equals(id))).getSingle();
      return [
        saved.name,
        saved.avatarKey,
        saved.currencyCode,
        saved.localRevision,
        saved.isSynced,
      ];
    }

    await db.customStatement('UPDATE profiles SET is_synced = 1');
    await repository.update(
      profileId: 'a',
      name: 'a',
      avatar: ProfileAvatar.llama,
    );
    expect(await row('a'), ['a', 'llama', 'USD', 1, 1]);

    await repository.update(
      profileId: 'a',
      name: '  Travel  ',
      avatar: ProfileAvatar.boba,
    );
    expect(await row('a'), ['Travel', 'boba', 'USD', 2, 0]);
    expect(await row('b'), ['b', 'llama', 'USD', 1, 1]);
  });

  test('Update rejects a blank name and a missing profile', () async {
    await expectLater(
      () => repository.update(
        profileId: 'a',
        name: '  ',
        avatar: ProfileAvatar.neko,
      ),
      throwsArgumentError,
    );
    await expectLater(
      repository.update(
        profileId: 'missing',
        name: 'Name',
        avatar: ProfileAvatar.neko,
      ),
      throwsProblem(Problem.profileMissing),
    );
  });
}
