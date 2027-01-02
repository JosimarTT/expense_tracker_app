import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/dates/month_key.dart';
import '../../../core/errors/user_error.dart';
import '../../budgets/domain/budget_rule.dart' as domain;
import '../../profiles/data/local_profile_repository.dart';
import '../../schedules/data/local_schedule_repository.dart';
import '../domain/backup_repository.dart';

const _app = 'expense_tracker';

/// Increase after any schema change, so older files are rejected, not misread.
const backupFormatVersion = 5;

class LocalBackupRepository implements BackupRepository {
  LocalBackupRepository(this._database);

  final AppDatabase _database;

  @override
  Future<String> export(DateTime now) => _database.transaction(() async {
    Future<List<Map<String, dynamic>>>
    rows<T extends Table, D extends DataClass>(TableInfo<T, D> table) async => [
      for (final row in await _database.select(table).get()) row.toJson(),
    ];

    return jsonEncode({
      'app': _app,
      'format_version': backupFormatVersion,
      'created_at': now.millisecondsSinceEpoch,
      'tables': {
        'profiles': await rows(_database.profiles),
        'categories': await rows(_database.categories),
        'transactions': await rows(_database.transactions),
        'budgets': await rows(_database.budgets),
        'budget_buckets': await rows(_database.budgetBuckets),
        'transaction_schedules': await rows(_database.transactionSchedules),
        'schedule_occurrences': await rows(_database.scheduleOccurrences),
        'app_settings': await rows(_database.appSettings),
      },
    });
  });

  @override
  Future<BackupInfo> inspect(String contents) async {
    final backup = await _load(contents);
    final device = await _database.transaction(() async {
      return (
        profiles: await _database.select(_database.profiles).get(),
        transactions: await (_database.select(
          _database.transactions,
        )..where((row) => row.deletedAt.isNull())).get(),
      );
    });
    final deviceNames = {
      for (final row in device.profiles) row.profileId: row.name,
    };
    int count(List<Transaction> rows, String id) => rows
        .where((row) => row.profileId == id && row.deletedAt == null)
        .length;

    return BackupInfo(
      createdAt: backup.createdAt,
      profiles: [
        for (final profile in backup.profiles)
          BackupProfile(
            id: profile.profileId,
            name: profile.name,
            currencyCode: profile.currencyCode,
            transactionCount: count(backup.transactions, profile.profileId),
            deviceName: deviceNames[profile.profileId],
            deviceTransactionCount: count(
              device.transactions,
              profile.profileId,
            ),
            isDamaged: backup.damaged.contains(profile.profileId),
            sharesName: device.profiles.any(
              (row) =>
                  row.profileId != profile.profileId &&
                  row.name.trim().toLowerCase() ==
                      profile.name.trim().toLowerCase(),
            ),
          ),
      ],
    );
  }

  @override
  Future<void> restore(String contents, {Set<String>? profileIds}) async {
    final backup = await _load(contents);
    if (profileIds != null && profileIds.any(backup.damaged.contains)) {
      throw const ProblemError(Problem.damagedBackup);
    }
    try {
      await _database.transaction(
        () => profileIds == null
            ? _replaceAll(backup)
            : _replaceProfiles(backup, profileIds),
      );
    } on Object {
      throw const ProblemError(Problem.backupNotWritten);
    }
  }

  Future<void> _replaceAll(_Backup backup) async {
    await _deleteAll();
    await _insert(
      backup.only({
        for (final row in backup.profiles)
          if (!backup.damaged.contains(row.profileId)) row.profileId,
      }),
    );
    await _database.batch(
      (batch) => batch.insertAll(_database.appSettings, [
        for (final row in backup.settings)
          backup.damaged.contains(row.activeProfileId)
              ? row.copyWith(activeProfileId: const Value(null))
              : row,
      ]),
    );
  }

  Future<void> _deleteAll() async {
    // Children go before the rows they reference.
    for (final table in <TableInfo<Table, Object?>>[
      _database.appSettings,
      _database.scheduleOccurrences,
      _database.transactionSchedules,
      _database.budgetBuckets,
      _database.budgets,
      _database.transactions,
      _database.categories,
      _database.profiles,
    ]) {
      await _database.delete(table).go();
    }
  }

  Future<void> _replaceProfiles(_Backup backup, Set<String> ids) async {
    // Deleting a profile clears it as the selected one.
    final settings = await _database
        .select(_database.appSettings)
        .getSingleOrNull();
    final existing = await _database.select(_database.profiles).get();
    for (final row in existing) {
      if (ids.contains(row.profileId)) {
        await LocalProfileRepository(_database)
            .deletePermanently(row.profileId);
      }
    }
    await _insert(backup.only(ids));
    if (settings != null) {
      await _database.update(_database.appSettings).replace(settings);
    }
  }

  /// Adds every row except the settings, parents first.
  Future<void> _insert(_Backup backup) => _database.batch((batch) {
    batch
      ..insertAll(_database.profiles, backup.profiles)
      ..insertAll(_database.categories, backup.categories)
      ..insertAll(_database.transactions, backup.transactions)
      ..insertAll(_database.budgets, backup.budgets)
      ..insertAll(_database.budgetBuckets, backup.budgetBuckets)
      ..insertAll(_database.transactionSchedules, backup.schedules)
      ..insertAll(_database.scheduleOccurrences, backup.occurrences);
  });

  /// Parses the file and finds the profiles that cannot be restored.
  Future<_Backup> _load(String contents) async {
    final backup = _parse(contents);
    for (final profile in backup.profiles) {
      try {
        _checkLoadable(backup.only({profile.profileId}));
      } on ArgumentError {
        // A value is outside what the app supports.
        backup.damaged.add(profile.profileId);
      } on FormatException {
        // A date or month cannot be read.
        backup.damaged.add(profile.profileId);
      } on UserError {
        // A schedule or budget breaks a rule of the app.
        backup.damaged.add(profile.profileId);
      }
    }
    backup.damaged.addAll(await _rejectedByDatabase(backup));
    if (backup.profiles.isNotEmpty &&
        backup.profiles.every(
          (row) => backup.damaged.contains(row.profileId),
        )) {
      throw const ProblemError(Problem.damagedBackup);
    }
    return backup;
  }

  /// The profiles whose rows the database refuses. Writes each one to emptied
  /// tables, then rolls everything back.
  Future<Set<String>> _rejectedByDatabase(_Backup backup) async {
    final rejected = <String>{};
    try {
      await _database.transaction(() async {
        await _deleteAll();
        for (final profile in backup.profiles) {
          try {
            await _database.transaction(
              () => _insert(backup.only({profile.profileId})),
            );
          } on Object {
            rejected.add(profile.profileId);
          }
        }
        throw const _Rollback();
      });
    } on _Rollback {
      // Expected: nothing is kept.
    }
    return rejected;
  }

  _Backup _parse(String contents) {
    final Object? file;
    try {
      file = jsonDecode(contents);
    } on FormatException {
      throw const ProblemError(Problem.notABackup);
    }
    if (file is! Map<String, dynamic> || file['app'] != _app) {
      throw const ProblemError(Problem.notABackup);
    }
    if (file['format_version'] != backupFormatVersion) {
      throw const ProblemError(Problem.incompatibleBackup);
    }
    final createdAt = file['created_at'];
    final tables = file['tables'];
    if (createdAt is! int || tables is! Map<String, dynamic>) {
      throw const ProblemError(Problem.damagedBackup);
    }

    final damaged = <String>{};
    List<T> rows<T>(String name, T Function(Map<String, dynamic>) read) {
      final list = tables[name];
      if (list is! List) throw const ProblemError(Problem.damagedBackup);
      final result = <T>[];
      for (final row in list) {
        if (row is! Map<String, dynamic>) {
          throw const ProblemError(Problem.damagedBackup);
        }
        try {
          result.add(read(row));
        } on TypeError {
          // A value is missing or has the wrong type. Without its profile row
          // or ID, there is no profile to hold it against.
          final profileId = row['profile_id'];
          if (name == 'profiles' || profileId is! String) {
            throw const ProblemError(Problem.damagedBackup);
          }
          damaged.add(profileId);
        }
      }
      return result;
    }

    final _Backup backup;
    try {
      backup = _Backup(
        createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt),
        profiles: rows('profiles', Profile.fromJson),
        categories: rows('categories', Category.fromJson),
        transactions: rows('transactions', Transaction.fromJson),
        budgets: rows('budgets', Budget.fromJson),
        budgetBuckets: rows('budget_buckets', BudgetBucket.fromJson),
        schedules: rows('transaction_schedules', TransactionSchedule.fromJson),
        occurrences: rows('schedule_occurrences', ScheduleOccurrence.fromJson),
        settings: rows('app_settings', AppSetting.fromJson),
        damaged: damaged,
      );
    } on ArgumentError {
      // The date is outside the supported range.
      throw const ProblemError(Problem.damagedBackup);
    }

    // A row of a profile the file does not hold would be silently left out.
    final ids = {for (final row in backup.profiles) row.profileId};
    final owners = [
      for (final row in backup.categories) row.profileId,
      for (final row in backup.transactions) row.profileId,
      for (final row in backup.budgets) row.profileId,
      for (final row in backup.budgetBuckets) row.profileId,
      for (final row in backup.schedules) row.profileId,
      for (final row in backup.occurrences) row.profileId,
      ...damaged,
    ];
    if (!ids.containsAll(owners)) {
      throw const ProblemError(Problem.damagedBackup);
    }
    return backup;
  }

  /// Applies the rules that the database does not enforce, so that a restore
  /// never writes data the app fails to load.
  void _checkLoadable(_Backup backup) {
    for (final budget in backup.budgets) {
      if (budget.deletedAt != null) continue;
      domain.BudgetRule(
        id: budget.budgetId,
        profileId: budget.profileId,
        name: budget.name,
        month: parseMonthKey(budget.month),
        buckets: [
          for (final bucket in backup.budgetBuckets)
            if (bucket.profileId == budget.profileId &&
                bucket.budgetId == budget.budgetId &&
                bucket.deletedAt == null)
              domain.BudgetBucket(
                id: bucket.bucketId,
                name: bucket.name,
                allocationBps: bucket.allocationBps,
              ),
        ],
      );
    }
    for (final schedule in backup.schedules) {
      if (schedule.deletedAt == null) scheduleFromRow(schedule);
    }
    for (final month in [
      for (final profile in backup.profiles) profile.autoSavingsSince,
      for (final entry in backup.transactions) entry.savingsMonth,
    ]) {
      // Read the same way as when unused money is calculated.
      if (month != null) DateTime.parse('$month-01');
    }
    for (final category in backup.categories) {
      if (category.goalDate case final date?) DateTime.parse(date);
    }
  }
}

/// Thrown to undo a trial write.
class _Rollback implements Exception {
  const _Rollback();
}

class _Backup {
  const _Backup({
    required this.createdAt,
    required this.profiles,
    required this.categories,
    required this.transactions,
    required this.budgets,
    required this.budgetBuckets,
    required this.schedules,
    required this.occurrences,
    required this.settings,
    required this.damaged,
  });

  /// The IDs of the profiles that cannot be restored.
  final Set<String> damaged;

  final DateTime createdAt;
  final List<Profile> profiles;
  final List<Category> categories;
  final List<Transaction> transactions;
  final List<Budget> budgets;
  final List<BudgetBucket> budgetBuckets;
  final List<TransactionSchedule> schedules;
  final List<ScheduleOccurrence> occurrences;
  final List<AppSetting> settings;

  /// The rows of the profiles in [ids], without the settings.
  _Backup only(Set<String> ids) {
    List<T> pick<T>(List<T> rows, String Function(T) profileId) => [
      for (final row in rows)
        if (ids.contains(profileId(row))) row,
    ];

    return _Backup(
      createdAt: createdAt,
      profiles: pick(profiles, (row) => row.profileId),
      categories: pick(categories, (row) => row.profileId),
      transactions: pick(transactions, (row) => row.profileId),
      budgets: pick(budgets, (row) => row.profileId),
      budgetBuckets: pick(budgetBuckets, (row) => row.profileId),
      schedules: pick(schedules, (row) => row.profileId),
      occurrences: pick(occurrences, (row) => row.profileId),
      settings: const [],
      damaged: const {},
    );
  }
}
