import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/wall_clock.dart';
import '../../../core/errors/user_error.dart';
import '../../../core/ids/id_generator.dart';
import '../../../core/ids/require_id.dart';
import '../../profiles/data/local_category_repository.dart';
import '../../profiles/domain/category.dart';
import '../../profiles/domain/category_options.dart';
import '../../savings/data/local_savings_repository.dart';
import '../domain/financial_transaction.dart';
import '../domain/transaction_csv.dart';
import '../domain/transaction_import.dart';

class LocalTransactionImportRepository implements TransactionImportRepository {
  LocalTransactionImportRepository(
    this._database,
    this._ids, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final AppDatabase _database;
  final IdGenerator _ids;
  final DateTime Function() _now;

  @override
  Future<ImportPreview> preview(
    String profileId,
    String contents, {
    required bool dayFirst,
  }) => _database.transaction(() async {
    final (file, device) = await _read(profileId, contents, dayFirst);
    final add = _plan(file, device, ImportMode.add);
    final replace = _plan(file, device, ImportMode.replace);
    bool generated(CsvTransaction row) =>
        device.transactions[row.id]?.savingsMonth != null;
    final rows = [
      for (final row in file.rows)
        if (!generated(row)) row,
    ];
    return ImportPreview(
      transactions: rows.length,
      onDevice: rows.length - add.changes.added,
      withoutId: rows.where((row) => row.id == null).length,
      unusedMoney: file.unusedMoneyRows + file.rows.length - rows.length,
      add: add.changes,
      replace: replace.changes,
      ambiguousDate: file.ambiguousDate,
    );
  });

  @override
  Future<ImportChanges> import(
    String profileId,
    String contents, {
    required ImportMode mode,
    required bool dayFirst,
  }) => _database.transaction(() async {
    final (file, device) = await _read(profileId, contents, dayFirst);
    final plan = _plan(file, device, mode);
    if (plan.changes.isEmpty) return plan.changes;

    final categories = LocalCategoryRepository(_database);
    final categoryIds = <_CategoryKey, String>{};
    for (final MapEntry(:key, value: name) in plan.newCategories.entries) {
      final id = _ids.generate();
      categoryIds[key] = id;
      await categories.save(
        profileId,
        TransactionCategory(
          id: id,
          name: name,
          type: key.$1,
          iconKey: 'category',
          colorArgb: CategoryOptions.neutralColor,
          defaultBudgetBucket: key.$1 == TransactionType.expense
              ? 'wants'
              : null,
        ),
      );
    }

    final now = _now().toUtc().millisecondsSinceEpoch;
    await _database.batch((batch) {
      batch.insertAllOnConflictUpdate(_database.transactions, [
        for (final (:row, :existing, :categoryId) in plan.writes)
          TransactionsCompanion.insert(
            profileId: profileId,
            transactionId: existing?.transactionId ?? row.id ?? _ids.generate(),
            notes: Value(row.notes),
            amountMinor: row.amountMinor,
            type: row.type.name,
            paidFromSavings: Value(row.paidFromSavings ? 1 : 0),
            categoryId:
                categoryId ?? categoryIds[_key(row.type, row.categoryName)]!,
            occurredAt: _occurredAt(row, existing),
            createdAt: existing?.createdAt ?? now,
            updatedAt: now,
            deletedAt: const Value(null),
            localRevision: Value((existing?.localRevision ?? 0) + 1),
            isSynced: const Value(0),
          ),
        for (final existing in plan.removals)
          existing
              .toCompanion(false)
              .copyWith(
                deletedAt: Value(now),
                updatedAt: Value(now),
                localRevision: Value(existing.localRevision + 1),
                isSynced: const Value(0),
              ),
      ]);
    });
    await LocalSavingsRepository(
      _database,
      ids: _ids,
    ).recalculateUnusedMoney(profileId, _now());
    return plan.changes;
  });

  Future<(TransactionCsv, _Device)> _read(
    String profileId,
    String contents,
    bool dayFirst,
  ) async {
    requireId(profileId);
    final profile = await _database.findActiveProfile(profileId);
    if (profile == null) {
      throw const ProblemError(Problem.profileInactive);
    }
    final file = parseTransactionsCsv(
      contents,
      currencyCode: profile.currencyCode,
      currencyScale: profile.currencyScale,
      dayFirst: dayFirst,
    );
    final transactions = await (_database.select(
      _database.transactions,
    )..where((row) => row.profileId.equals(profileId))).get();
    final categories = await (_database.select(
      _database.categories,
    )..where((row) => row.profileId.equals(profileId))).get();
    return (
      file,
      _Device({
        for (final row in transactions) row.transactionId: row,
      }, categories),
    );
  }

  _Plan _plan(TransactionCsv file, _Device device, ImportMode mode) {
    // Active categories first, so a name prefers one of them.
    final byName = <_CategoryKey, String>{};
    for (final archived in [false, true]) {
      for (final category in device.categories) {
        if ((category.deletedAt != null) != archived) continue;
        byName.putIfAbsent(
          _key(TransactionType.values.byName(category.type), category.name),
          () => category.categoryId,
        );
      }
    }
    final keys = {
      for (final category in device.categories)
        category.categoryId: _key(
          TransactionType.values.byName(category.type),
          category.name,
        ),
    };

    final writes = <_Write>[];
    final newCategories = <_CategoryKey, String>{};
    final kept = <String>{};
    var added = 0, changed = 0;
    for (final row in file.rows) {
      final existing = device.transactions[row.id];
      // Automatic savings are recalculated, never imported.
      if (existing?.savingsMonth != null) continue;
      if (existing != null) kept.add(existing.transactionId);
      final active = existing != null && existing.deletedAt == null;
      if (active && mode == ImportMode.add) continue;

      final key = _key(row.type, row.categoryName);
      // Two categories may share a name, so an entry keeps its own.
      final categoryId = keys[existing?.categoryId] == key
          ? existing!.categoryId
          : byName[key];
      if (active &&
          existing.type == row.type.name &&
          existing.categoryId == categoryId &&
          existing.amountMinor == row.amountMinor &&
          (existing.paidFromSavings == 1) == row.paidFromSavings &&
          existing.notes == row.notes &&
          existing.occurredAt == _occurredAt(row, existing)) {
        continue;
      }
      if (categoryId == null) {
        newCategories.putIfAbsent(key, () => row.categoryName);
      }
      active ? changed++ : added++;
      writes.add((row: row, existing: existing, categoryId: categoryId));
    }
    final removals = [
      if (mode == ImportMode.replace)
        for (final existing in device.transactions.values)
          if (existing.deletedAt == null &&
              existing.savingsMonth == null &&
              !kept.contains(existing.transactionId))
            existing,
    ];
    return _Plan(
      writes,
      removals,
      newCategories,
      ImportChanges(
        added: added,
        changed: changed,
        deleted: removals.length,
        newCategories: newCategories.values.toList(),
      ),
    );
  }

  _CategoryKey _key(TransactionType type, String name) =>
      (type, name.trim().toLowerCase());

  /// A file holds no finer time than it shows, so a row within the stored
  /// minute keeps the stored time.
  int _occurredAt(CsvTransaction row, Transaction? existing) {
    final time = toWallClockMillis(row.occurredAt);
    if (existing == null || row.occurredAt.second != 0) return time;
    final stored = existing.occurredAt;
    return stored - stored % Duration.millisecondsPerMinute == time
        ? stored
        : time;
  }
}

typedef _CategoryKey = (TransactionType, String);

/// A row to write; [categoryId] is null for a category still to be created.
typedef _Write = ({
  CsvTransaction row,
  Transaction? existing,
  String? categoryId,
});

/// Everything the profile holds, tombstones included.
class _Device {
  const _Device(this.transactions, this.categories);

  final Map<String, Transaction> transactions;
  final List<Category> categories;
}

class _Plan {
  const _Plan(this.writes, this.removals, this.newCategories, this.changes);

  final List<_Write> writes;
  final List<Transaction> removals;
  final Map<_CategoryKey, String> newCategories;
  final ImportChanges changes;
}
