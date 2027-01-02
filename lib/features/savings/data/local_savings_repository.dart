import 'package:drift/drift.dart';

import '../../../core/errors/user_error.dart';
import '../../../core/money/minor_units.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/wall_clock.dart';
import '../../../core/dates/month_key.dart';
import '../../../core/ids/id_generator.dart';
import '../domain/savings_repository.dart';
import '../../profiles/domain/category.dart';

class LocalSavingsRepository implements SavingsRepository {
  LocalSavingsRepository(this._database, {IdGenerator? ids})
    : _ids = ids ?? UuidV7IdGenerator();

  final AppDatabase _database;
  final IdGenerator _ids;

  @override
  Future<void> setAutoSavings(String profileId, bool enabled, DateTime now) =>
      _database.transaction(() async {
        final profile = await _database.findActiveProfile(profileId);
        if (profile == null) {
          throw const ProblemError(Problem.profileMissing);
        }
        if ((profile.autoSavings == 1) == enabled) return;
        await (_database.update(
          _database.profiles,
        )..where((row) => row.profileId.equals(profileId))).write(
          ProfilesCompanion(
            autoSavings: Value(enabled ? 1 : 0),
            autoSavingsSince: Value(enabled ? monthKey(now) : null),
            updatedAt: Value(now.toUtc().millisecondsSinceEpoch),
            localRevision: Value(profile.localRevision + 1),
            isSynced: const Value(0),
          ),
        );
        await recalculateUnusedMoney(profileId, now);
      });

  /// Creates, corrects or removes the unused-money entry of finished months.
  /// [changedMonths] limits this to those months and the previous one, which may
  /// have ended since the last full run; null covers every month.
  @override
  Future<void> recalculateUnusedMoney(
    String profileId,
    DateTime now, {
    Set<String>? changedMonths,
  }) => _database.transaction(() async {
    final profile = await _database.findActiveProfile(profileId);
    if (profile == null) {
      throw const ProblemError(Problem.profileMissing);
    }
    final current = DateTime(now.year, now.month);
    final generated =
        await (_database.select(_database.transactions)..where(
              (row) =>
                  row.profileId.equals(profileId) &
                  row.savingsMonth.isNotNull(),
            ))
            .get();
    // The note uses the category's name, in the profile's language.
    final unused =
        await (_database.select(_database.categories)..where(
              (row) =>
                  row.profileId.equals(profileId) &
                  row.categoryId.equals(TransactionCategory.unusedMoneyId),
            ))
            .getSingleOrNull();
    final unusedName = unused?.name ?? 'Unused money';
    final months = generated.map((row) => row.savingsMonth!).toSet();
    if (profile.autoSavings == 1 && profile.autoSavingsSince != null) {
      var month = DateTime.parse('${profile.autoSavingsSince!}-01');
      while (month.isBefore(current)) {
        months.add(monthKey(month));
        month = DateTime(month.year, month.month + 1);
      }
    }
    if (changedMonths != null) {
      final previous = monthKey(DateTime(now.year, now.month - 1));
      months.retainAll({...changedMonths, previous});
    }
    for (final month in months) {
      final start = DateTime.parse('$month-01');
      if (!start.isBefore(current)) continue;
      final end = DateTime(start.year, start.month + 1);
      final entries =
          await (_database.select(_database.transactions)..where(
                (row) =>
                    row.profileId.equals(profileId) &
                    row.deletedAt.isNull() &
                    row.savingsMonth.isNull() &
                    row.paidFromSavings.equals(0) &
                    row.occurredAt.isBiggerOrEqualValue(
                      toWallClockMillis(start),
                    ) &
                    row.occurredAt.isSmallerThanValue(toWallClockMillis(end)),
              ))
              .get();
      var remaining = BigInt.zero;
      for (final entry in entries) {
        final amount = BigInt.from(entry.amountMinor);
        remaining += entry.type == 'income' ? amount : -amount;
      }
      if (remaining > maxMinorUnitsBig) {
        throw const ProblemError(Problem.unusedMoneyOutOfRange);
      }
      final existing = generated
          .where((row) => row.savingsMonth == month)
          .firstOrNull;
      final timestamp = now.toUtc().millisecondsSinceEpoch;
      if (remaining <= BigInt.zero) {
        if (existing != null && existing.deletedAt == null) {
          await (_database.update(_database.transactions)..where(
                (row) =>
                    row.profileId.equals(profileId) &
                    row.transactionId.equals(existing.transactionId),
              ))
              .write(
                TransactionsCompanion(
                  deletedAt: Value(timestamp),
                  updatedAt: Value(timestamp),
                  localRevision: Value(existing.localRevision + 1),
                  isSynced: const Value(0),
                ),
              );
        }
        continue;
      }
      final amount = remaining.toInt();
      if (existing?.deletedAt == null && existing?.amountMinor == amount) {
        continue;
      }
      await _database
          .into(_database.transactions)
          .insertOnConflictUpdate(
            TransactionsCompanion.insert(
              profileId: profileId,
              transactionId: existing?.transactionId ?? _ids.generate(),
              notes: Value('$unusedName - $month'),
              amountMinor: amount,
              type: 'savings',
              categoryId: TransactionCategory.unusedMoneyId,
              savingsMonth: Value(month),
              occurredAt: toWallClockMillis(end) - 1,
              createdAt: existing?.createdAt ?? timestamp,
              updatedAt: timestamp,
              deletedAt: const Value(null),
              localRevision: Value((existing?.localRevision ?? 0) + 1),
              isSynced: const Value(0),
            ),
          );
    }
  });
}
