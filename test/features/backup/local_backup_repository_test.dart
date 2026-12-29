import 'dart:convert';

import 'package:drift/native.dart';
import 'package:expense_tracker_app/core/database/app_database.dart';
import 'package:expense_tracker_app/features/backup/data/local_backup_repository.dart';
import 'package:flutter_test/flutter_test.dart';

/// Rows in every table, with a tombstone, an archived category, null and empty
/// values and the largest amount.
Future<void> fill(AppDatabase db, String profile) async {
  Future<void> insert(String sql) => db.customStatement(sql);
  await insert(
    'INSERT INTO profiles (profile_id, name, avatar_key, currency_code, '
    'currency_scale, auto_savings, auto_savings_since, created_at, updated_at, '
    "local_revision, is_synced) VALUES ('$profile', 'Ünï $profile', 'boba', "
    "'JPY', 0, 1, '2026-01', 1, 2, 7, 1)",
  );
  await insert(
    'INSERT INTO categories (profile_id, category_id, name, type, icon_key, '
    'color_argb, default_budget_bucket, created_at, updated_at, deleted_at, '
    'monthly_limit_minor) '
    "VALUES ('$profile', 'food', 'Food', 'expense', 'food', 4294901760, "
    "'needs', 1, 2, 3, 5000)",
  );
  await insert(
    'INSERT INTO transactions (profile_id, transaction_id, notes, '
    'amount_minor, type, category_id, occurred_at, created_at, updated_at, '
    'deleted_at, paid_from_savings) '
    "VALUES ('$profile', 'large', '', 9223372036854775807, "
    "'expense', 'food', -1000, 1, 2, NULL, 1), ('$profile', 'gone', 'Old', 5, "
    "'expense', 'food', 1000, 1, 2, 3, 0)",
  );
  await insert(
    'INSERT INTO budgets (profile_id, budget_id, name, month, created_at, '
    "updated_at) VALUES ('$profile', 'budget', 'Monthly', '2026-10', 1, 2)",
  );
  await insert(
    'INSERT INTO budget_buckets (profile_id, budget_id, bucket_id, name, '
    "allocation_bps, created_at, updated_at) VALUES ('$profile', 'budget', "
    "'needs', 'Needs', 10000, 1, 2)",
  );
  await insert(
    'INSERT INTO transaction_schedules (profile_id, schedule_id, name, '
    'amount_minor, type, category_id, start_date, repeat_unit, '
    'repeat_interval, automatic, next_index, paused, created_at, updated_at) '
    "VALUES ('$profile', 'rent', 'Rent', 100, 'expense', 'food', "
    "'2026-10-01', 'month', 1, 0, 1, 1, 1, 2)",
  );
  await insert(
    'INSERT INTO schedule_occurrences (profile_id, schedule_id, '
    'occurrence_index, due_date, transaction_id, resolved_at) '
    "VALUES ('$profile', 'rent', 0, '2026-10-01', NULL, 4)",
  );
  await insert(
    'INSERT OR REPLACE INTO app_settings (settings_id, theme_mode, palette, '
    "active_profile_id) VALUES (1, 'dark', 'honey', '$profile')",
  );
}

void main() {
  late AppDatabase source;
  late AppDatabase target;
  final now = DateTime(2026, 12, 28, 10);

  setUp(() async {
    source = AppDatabase.forTesting(NativeDatabase.memory());
    target = AppDatabase.forTesting(NativeDatabase.memory());
    await fill(source, 'a');
    await fill(target, 'other');
  });
  tearDown(() async {
    await source.close();
    await target.close();
  });

  Future<Map<String, dynamic>> tables(AppDatabase db) async =>
      (jsonDecode(await LocalBackupRepository(db).export(now))
              as Map<String, dynamic>)['tables']
          as Map<String, dynamic>;

  test('a restore replaces all data with exactly the backup', () async {
    final backup = await LocalBackupRepository(source).export(now);
    final info = await LocalBackupRepository(target).inspect(backup);
    expect(info.createdAt, now);
    expect(info.profiles.single.transactionCount, 1);
    expect(info.profiles.single.deviceName, isNull);

    await LocalBackupRepository(target).restore(backup);

    final expected = await tables(source);
    expect(
      expected.keys,
      unorderedEquals(source.allTables.map((table) => table.actualTableName)),
    );
    expect(expected.values, everyElement(isNotEmpty));
    expect(await tables(target), expected);
  });

  test('a file that cannot be restored changes nothing', () async {
    final backup = await LocalBackupRepository(source).export(now);
    final before = await tables(target);
    String changed(void Function(Map<String, dynamic> file) change) {
      final file = jsonDecode(backup) as Map<String, dynamic>;
      change(file);
      return jsonEncode(file);
    }

    Map<String, dynamic> firstRow(Map<String, dynamic> file, String table) =>
        ((file['tables'] as Map)[table] as List).first as Map<String, dynamic>;

    final repository = LocalBackupRepository(target);
    for (final (contents, message) in [
      ('not json', 'not an Expense Tracker backup'),
      (changed((file) => file['app'] = 'other'), 'not an Expense Tracker'),
      (changed((file) => file['format_version'] = 1), 'incompatible version'),
      (changed((file) => (file['tables'] as Map).remove('budgets')), 'damaged'),
      (
        changed(
          (file) => firstRow(file, 'transactions')['amount_minor'] = 12.5,
        ),
        'damaged',
      ),
      (changed((file) => file['created_at'] = 9000000000000000), 'damaged'),
    ]) {
      final rejected = throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains(message),
        ),
      );
      await expectLater(repository.inspect(contents), rejected);
      await expectLater(repository.restore(contents), rejected);
    }

    // Found only while writing, after the old rows are deleted.
    await expectLater(
      repository.restore(
        changed(
          (file) => firstRow(file, 'transactions')['category_id'] = 'missing',
        ),
      ),
      throwsStateError,
    );
    expect(await tables(target), before);
  });

  /// The rows of [profile] in every table but the settings.
  Future<Map<String, Object>> rowsOf(AppDatabase db, String profile) async => {
    for (final MapEntry(:key, :value) in (await tables(db)).entries)
      if (key != 'app_settings')
        key: [
          for (final row in value as List)
            if ((row as Map)['profile_id'] == profile) row,
        ],
  };

  test('restoring chosen profiles keeps all other data and settings', () async {
    await fill(source, 'b');
    await fill(source, 'c');
    await fill(target, 'a');
    await target.customStatement(
      "UPDATE profiles SET name = 'ünï b ' WHERE profile_id = 'other'",
    );
    await target.customStatement(
      "UPDATE transactions SET notes = 'newer' WHERE profile_id = 'a'",
    );
    await target.customStatement(
      "UPDATE app_settings SET theme_mode = 'light', active_profile_id = 'a'",
    );
    final repository = LocalBackupRepository(target);
    final backup = await LocalBackupRepository(source).export(now);
    final other = await rowsOf(target, 'other');
    final settings = (await tables(target))['app_settings'];

    final info = await repository.inspect(backup);
    expect(
      [
        for (final profile in info.profiles)
          (
            profile.id,
            profile.deviceName,
            profile.deviceTransactionCount,
            profile.sharesName,
          ),
      ],
      unorderedEquals([
        ('a', 'Ünï a', 1, false),
        ('b', null, 0, true),
        ('c', null, 0, false),
      ]),
    );

    await repository.restore(backup, profileIds: {'a', 'b'});

    expect(await rowsOf(target, 'a'), await rowsOf(source, 'a'));
    expect(await rowsOf(target, 'b'), await rowsOf(source, 'b'));
    expect(await rowsOf(target, 'other'), other);
    expect(
      (await target.select(target.profiles).get()).map((row) => row.profileId),
      unorderedEquals(['a', 'b', 'other']),
    );
    // Replacing the selected profile keeps it selected.
    expect((await tables(target))['app_settings'], settings);

    // A failure while writing keeps the profile that was being replaced.
    final before = await tables(target);
    final broken = jsonDecode(backup) as Map<String, dynamic>;
    for (final row in (broken['tables'] as Map)['transactions'] as List) {
      (row as Map)['category_id'] = 'missing';
    }
    await expectLater(
      repository.restore(jsonEncode(broken), profileIds: {'a'}),
      throwsStateError,
    );
    expect(await tables(target), before);
  });

  test('a schema change needs a new backup format version', () {
    // After changing these columns, increase backupFormatVersion.
    expect(backupFormatVersion, 3);
    expect(
      {
        for (final table in source.allTables)
          table.actualTableName: table.$columns
              .map((column) => column.name)
              .join(' '),
      },
      {
        'profiles':
            'profile_id name avatar_key currency_code currency_scale '
            'auto_savings auto_savings_since created_at updated_at deleted_at '
            'local_revision is_synced',
        'categories':
            'profile_id category_id name type icon_key color_argb '
            'default_budget_bucket monthly_limit_minor created_at updated_at deleted_at '
            'local_revision is_synced',
        'transactions':
            'profile_id transaction_id notes amount_minor type savings_month '
            'paid_from_savings category_id occurred_at created_at updated_at '
            'deleted_at local_revision is_synced',
        'budgets':
            'profile_id budget_id name month created_at updated_at deleted_at '
            'local_revision is_synced',
        'budget_buckets':
            'profile_id budget_id bucket_id name allocation_bps created_at '
            'updated_at deleted_at local_revision is_synced',
        'transaction_schedules':
            'profile_id schedule_id name notes amount_minor type category_id '
            'start_date end_date repeat_unit repeat_interval automatic '
            'next_index paused created_at updated_at deleted_at local_revision '
            'is_synced',
        'schedule_occurrences':
            'profile_id schedule_id occurrence_index due_date transaction_id '
            'resolved_at',
        'app_settings': 'settings_id theme_mode palette active_profile_id',
      },
    );
  });
}
