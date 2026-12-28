import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../profiles/data/local_profile_repository.dart';
import '../domain/backup_repository.dart';

const _app = 'expense_tracker';

/// Increase after any schema change, so older files are rejected, not misread.
const backupFormatVersion = 2;

const _notABackup = 'This file is not an Expense Tracker backup.';
const _damaged = 'This backup is damaged or incomplete.';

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
    final backup = _parse(contents);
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
    final backup = _parse(contents);
    try {
      await _database.transaction(
        () => profileIds == null
            ? _replaceAll(backup)
            : _replaceProfiles(backup, profileIds),
      );
    } on Object {
      throw StateError(
        'The backup could not be written. Your data was not changed.',
      );
    }
  }

  Future<void> _replaceAll(_Backup backup) async {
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
    await _insert(backup);
    await _database.batch(
      (batch) => batch.insertAll(_database.appSettings, backup.settings),
    );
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

  _Backup _parse(String contents) {
    final Object? file;
    try {
      file = jsonDecode(contents);
    } on FormatException {
      throw const FormatException(_notABackup);
    }
    if (file is! Map<String, dynamic> || file['app'] != _app) {
      throw const FormatException(_notABackup);
    }
    if (file['format_version'] != backupFormatVersion) {
      throw const FormatException(
        'This backup was made by an incompatible version of the app.',
      );
    }
    final createdAt = file['created_at'];
    final tables = file['tables'];
    if (createdAt is! int || tables is! Map<String, dynamic>) {
      throw const FormatException(_damaged);
    }

    List<T> rows<T>(String name, T Function(Map<String, dynamic>) read) {
      final list = tables[name];
      if (list is! List) throw const FormatException(_damaged);
      return [
        for (final row in list)
          if (row is Map<String, dynamic>)
            read(row)
          else
            throw const FormatException(_damaged),
      ];
    }

    try {
      return _Backup(
        createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt),
        profiles: rows('profiles', Profile.fromJson),
        categories: rows('categories', Category.fromJson),
        transactions: rows('transactions', Transaction.fromJson),
        budgets: rows('budgets', Budget.fromJson),
        budgetBuckets: rows('budget_buckets', BudgetBucket.fromJson),
        schedules: rows('transaction_schedules', TransactionSchedule.fromJson),
        occurrences: rows('schedule_occurrences', ScheduleOccurrence.fromJson),
        settings: rows('app_settings', AppSetting.fromJson),
      );
    } on TypeError {
      // A value is missing or has the wrong type.
      throw const FormatException(_damaged);
    } on ArgumentError {
      // The date is outside the supported range.
      throw const FormatException(_damaged);
    }
  }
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
  });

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
    );
  }
}
