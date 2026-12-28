import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart' hide BudgetBucket;
import '../../../core/dates/month_key.dart';
import '../domain/entities/budget_rule.dart';
import '../domain/repositories/budget_repository.dart';

class LocalBudgetRepository implements BudgetRepository {
  LocalBudgetRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<List<BudgetRule>> watchBudgets(String profileId) {
    _requireId(profileId);
    return _database
        .customSelect(
          '''
      SELECT b.budget_id, b.name AS budget_name, b.month,
             k.bucket_id, k.name AS bucket_name, k.allocation_bps
      FROM budgets b
      LEFT JOIN budget_buckets k ON k.profile_id = b.profile_id
        AND k.budget_id = b.budget_id AND k.deleted_at IS NULL
      WHERE b.profile_id = ? AND b.deleted_at IS NULL
      ORDER BY b.month, b.budget_id,
        CASE k.bucket_id
          WHEN 'needs' THEN 0 WHEN 'wants' THEN 1 WHEN 'savings' THEN 2 ELSE 3
        END,
        k.bucket_id
      ''',
          variables: [Variable(profileId)],
          readsFrom: {_database.budgets, _database.budgetBuckets},
        )
        .watch()
        .map((rows) {
          final grouped = <String, List<QueryRow>>{};
          for (final row in rows) {
            grouped
                .putIfAbsent(row.read<String>('budget_id'), () => [])
                .add(row);
          }
          return [
            for (final entry in grouped.entries)
              _mapRule(profileId, entry.key, entry.value),
          ];
        });
  }

  BudgetRule _mapRule(String profileId, String id, List<QueryRow> rows) {
    final first = rows.first;
    return BudgetRule(
      id: id,
      profileId: profileId,
      name: first.read<String>('budget_name'),
      month: parseMonthKey(first.read<String>('month')),
      buckets: [
        for (final row in rows)
          if (row.readNullable<String>('bucket_id') case final bucketId?)
            BudgetBucket(
              id: bucketId,
              name: row.read<String>('bucket_name'),
              allocationBps: row.read<int>('allocation_bps'),
            ),
      ],
    );
  }

  @override
  Future<void> save(BudgetRule budget) => _database.transaction(() async {
    final profile =
        await (_database.select(_database.profiles)..where(
              (row) =>
                  row.profileId.equals(budget.profileId) &
                  row.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (profile == null) {
      throw StateError('The selected profile is no longer active.');
    }
    final sameMonth =
        await (_database.select(_database.budgets)..where(
              (row) =>
                  row.profileId.equals(budget.profileId) &
                  row.budgetId.equals(budget.id).not() &
                  row.deletedAt.isNull() &
                  row.month.equals(monthKey(budget.month)),
            ))
            .get();
    if (sameMonth.isNotEmpty) {
      throw StateError('This profile already has a budget for this month.');
    }
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _database.customInsert(
      '''
      INSERT INTO budgets
        (profile_id, budget_id, name, month, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?)
      ON CONFLICT(profile_id, budget_id) DO UPDATE SET
        name = excluded.name, month = excluded.month,
        updated_at = excluded.updated_at,
        deleted_at = NULL, is_synced = 0, local_revision = budgets.local_revision + 1
      ''',
      variables: [
        Variable(budget.profileId),
        Variable(budget.id),
        Variable(budget.name),
        Variable(monthKey(budget.month)),
        Variable(now),
        Variable(now),
      ],
      updates: {_database.budgets},
    );
    await _tombstoneBuckets(budget.profileId, budget.id, now);
    for (final bucket in budget.buckets) {
      await _database.customInsert(
        '''
        INSERT INTO budget_buckets
          (profile_id, budget_id, bucket_id, name, allocation_bps, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(profile_id, budget_id, bucket_id) DO UPDATE SET
          name = excluded.name, allocation_bps = excluded.allocation_bps,
          updated_at = excluded.updated_at, deleted_at = NULL, is_synced = 0
        ''',
        variables: [
          Variable(budget.profileId),
          Variable(budget.id),
          Variable(bucket.id),
          Variable(bucket.name),
          Variable(bucket.allocationBps),
          Variable(now),
          Variable(now),
        ],
        updates: {_database.budgetBuckets},
      );
    }
  });

  Future<void> _tombstoneBuckets(
    String profileId,
    String budgetId,
    int now,
  ) async {
    await _database.customUpdate(
      'UPDATE budget_buckets SET deleted_at = ?, updated_at = ?, '
      'is_synced = 0, local_revision = local_revision + 1 '
      'WHERE profile_id = ? AND budget_id = ?',
      variables: [
        Variable(now),
        Variable(now),
        Variable(profileId),
        Variable(budgetId),
      ],
      updates: {_database.budgetBuckets},
    );
  }

  @override
  Future<void> delete({required String profileId, required String budgetId}) {
    _requireId(profileId);
    _requireId(budgetId);
    return _database.transaction(() async {
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      final count = await _database.customUpdate(
        'UPDATE budgets SET deleted_at = ?, updated_at = ?, is_synced = 0, '
        'local_revision = local_revision + 1 '
        'WHERE profile_id = ? AND budget_id = ? AND deleted_at IS NULL',
        variables: [
          Variable(now),
          Variable(now),
          Variable(profileId),
          Variable(budgetId),
        ],
        updates: {_database.budgets},
      );
      if (count == 0) {
        throw StateError('No active budget found in the selected profile.');
      }
      await _tombstoneBuckets(profileId, budgetId, now);
    });
  }

  void _requireId(String id) {
    if (id.trim().isEmpty) throw ArgumentError('An identifier is required.');
  }
}
