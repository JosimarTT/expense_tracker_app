import 'package:drift/drift.dart';

import '../../../core/dates/calendar_date.dart';
import '../../../core/ids/require_id.dart';
import '../../../core/database/app_database.dart';
import '../../schedules/data/local_schedule_repository.dart'
    show scheduleFromRow;
import '../../transactions/domain/financial_transaction.dart';
import '../domain/category.dart';
import '../domain/category_options.dart';

class LocalCategoryRepository implements CategoryRepository {
  LocalCategoryRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<List<TransactionCategory>> watchCategories(String profileId) {
    requireId(profileId);
    final query = _database.select(_database.categories)
      ..where((row) => row.profileId.equals(profileId))
      ..orderBy([(row) => OrderingTerm.asc(row.name)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          TransactionCategory(
            id: row.categoryId,
            name: row.name,
            type: TransactionType.values.byName(row.type),
            iconKey: row.iconKey,
            colorArgb: row.colorArgb,
            defaultBudgetBucket: row.defaultBudgetBucket,
            isArchived: row.deletedAt != null,
            monthlyLimitMinor: row.monthlyLimitMinor,
            goalMinor: row.goalMinor,
            goalDate: switch (row.goalDate) {
              final date? => calendarDate(DateTime.parse(date)),
              null => null,
            },
          ),
      ],
    );
  }

  @override
  Future<void> save(String profileId, TransactionCategory category) async {
    requireId(profileId);
    _requireEditableCategory(category.id);
    if (category.id.trim().isEmpty || category.name.trim().isEmpty) {
      throw ArgumentError('Category name and identifier are required.');
    }
    if (!CategoryOptions.iconKeys.contains(category.iconKey)) {
      throw ArgumentError.value(
        category.iconKey,
        'iconKey',
        'Choose a predefined icon.',
      );
    }
    if (!CategoryOptions.colors.contains(category.colorArgb)) {
      throw ArgumentError.value(
        category.colorArgb,
        'colorArgb',
        'Choose a predefined color.',
      );
    }
    if (category.type != TransactionType.expense) {
      if (category.defaultBudgetBucket != null) {
        throw ArgumentError(
          'Only expense categories can have a Needs/Wants budget bucket.',
        );
      }
    } else if (category.defaultBudgetBucket != 'needs' &&
        category.defaultBudgetBucket != 'wants') {
      throw ArgumentError('Expense categories must default to Needs or Wants.');
    }

    final limit = category.monthlyLimitMinor;
    if (limit != null &&
        (limit <= 0 || category.type != TransactionType.expense)) {
      throw ArgumentError(
        'A monthly limit must be above zero, on an expense category.',
      );
    }

    final goal = category.goalMinor;
    if (goal != null &&
        (goal <= 0 || category.type != TransactionType.savings)) {
      throw ArgumentError(
        'A savings goal must be above zero, on a savings category.',
      );
    }
    final goalDate = category.goalDate;
    if (goalDate != null && goal == null) {
      throw ArgumentError('A target date needs a savings goal.');
    }

    await _database.transaction(() async {
      final profile = await _database.findActiveProfile(profileId);
      if (profile == null) {
        throw StateError('The selected profile is no longer active.');
      }
      final existing =
          await (_database.select(_database.categories)..where(
                (row) =>
                    row.profileId.equals(profileId) &
                    row.categoryId.equals(category.id),
              ))
              .getSingleOrNull();
      final referenced =
          await (_database.select(_database.transactions)
                ..where(
                  (row) =>
                      row.profileId.equals(profileId) &
                      row.categoryId.equals(category.id),
                )
                ..limit(1))
              .getSingleOrNull();
      final scheduleReferences =
          await (_database.select(_database.transactionSchedules)
                ..where(
                  (row) =>
                      row.profileId.equals(profileId) &
                      row.categoryId.equals(category.id),
                )
                ..limit(1))
              .getSingleOrNull();
      if (existing != null &&
          existing.type != category.type.name &&
          (referenced != null || scheduleReferences != null)) {
        throw StateError(
          'A category with history cannot change transaction type. '
          'Archive it and create a new category instead.',
        );
      }
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      await _database
          .into(_database.categories)
          .insertOnConflictUpdate(
            CategoriesCompanion.insert(
              profileId: profileId,
              categoryId: category.id,
              name: category.name.trim(),
              type: category.type.name,
              iconKey: Value(category.iconKey),
              colorArgb: Value(category.colorArgb),
              defaultBudgetBucket: Value(category.defaultBudgetBucket),
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
              deletedAt: Value(existing?.deletedAt),
              monthlyLimitMinor: Value(limit),
              goalMinor: Value(goal),
              goalDate: Value(
                goalDate == null ? null : calendarDateText(goalDate),
              ),
              localRevision: Value((existing?.localRevision ?? 0) + 1),
              isSynced: const Value(0),
            ),
          );
    });
  }

  @override
  Future<bool> canDelete({
    required String profileId,
    required String categoryId,
  }) async {
    requireId(profileId);
    requireId(categoryId);
    if (categoryId == TransactionCategory.unusedMoneyId) return false;
    final transaction =
        await (_database.select(_database.transactions)
              ..where(
                (row) =>
                    row.profileId.equals(profileId) &
                    row.categoryId.equals(categoryId) &
                    row.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    if (transaction != null) return false;
    final schedules =
        await (_database.select(_database.transactionSchedules)..where(
              (row) =>
                  row.profileId.equals(profileId) &
                  row.categoryId.equals(categoryId) &
                  row.deletedAt.isNull(),
            ))
            .get();
    return schedules.every((row) => scheduleFromRow(row).nextDate == null);
  }

  @override
  Future<void> setArchived({
    required String profileId,
    required String categoryId,
    required bool archived,
  }) async {
    requireId(profileId);
    requireId(categoryId);
    _requireEditableCategory(categoryId);
    await _database.transaction(() async {
      final category =
          await (_database.select(_database.categories)..where(
                (row) =>
                    row.profileId.equals(profileId) &
                    row.categoryId.equals(categoryId),
              ))
              .getSingleOrNull();
      if (category == null) throw StateError('No category found.');
      if ((category.deletedAt != null) == archived) return;
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      await (_database.update(_database.categories)..where(
            (row) =>
                row.profileId.equals(profileId) &
                row.categoryId.equals(categoryId),
          ))
          .write(
            CategoriesCompanion(
              deletedAt: Value(archived ? now : null),
              updatedAt: Value(now),
              localRevision: Value(category.localRevision + 1),
              isSynced: const Value(0),
            ),
          );
    });
  }

  @override
  Future<void> delete({
    required String profileId,
    required String categoryId,
  }) async {
    requireId(profileId);
    requireId(categoryId);
    _requireEditableCategory(categoryId);
    await _database.transaction(() async {
      final category =
          await (_database.select(_database.categories)..where(
                (row) =>
                    row.profileId.equals(profileId) &
                    row.categoryId.equals(categoryId),
              ))
              .getSingleOrNull();
      if (category == null) throw StateError('No category found.');
      if (!await canDelete(profileId: profileId, categoryId: categoryId)) {
        throw StateError(
          'This category has transactions or unfinished schedules. Archive it instead.',
        );
      }
      // Permanent category removal also purges its deleted transactions and its
      // canceled or completed schedules.
      final schedules = _database.selectOnly(_database.transactionSchedules)
        ..addColumns([_database.transactionSchedules.scheduleId])
        ..where(
          _database.transactionSchedules.profileId.equals(profileId) &
              _database.transactionSchedules.categoryId.equals(categoryId),
        );
      await (_database.delete(_database.scheduleOccurrences)..where(
            (row) =>
                row.profileId.equals(profileId) &
                row.scheduleId.isInQuery(schedules),
          ))
          .go();
      await (_database.delete(_database.transactionSchedules)..where(
            (row) =>
                row.profileId.equals(profileId) &
                row.categoryId.equals(categoryId),
          ))
          .go();
      await (_database.delete(_database.transactions)..where(
            (row) =>
                row.profileId.equals(profileId) &
                row.categoryId.equals(categoryId) &
                row.deletedAt.isNotNull(),
          ))
          .go();
      await (_database.delete(_database.categories)..where(
            (row) =>
                row.profileId.equals(profileId) &
                row.categoryId.equals(categoryId),
          ))
          .go();
    });
  }

  void _requireEditableCategory(String id) {
    if (id == TransactionCategory.unusedMoneyId) {
      throw StateError(
        'Unused money is managed by automatic savings and cannot be changed.',
      );
    }
  }
}
