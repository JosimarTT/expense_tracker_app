import 'dart:convert';

import 'package:drift/native.dart';
import 'package:expense_tracker_app/app/expense_tracker_app.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/core/database/app_database.dart'
    hide TransactionSchedule;
import 'package:expense_tracker_app/core/database/wall_clock.dart';
import 'package:expense_tracker_app/core/errors/user_error.dart';
import 'package:expense_tracker_app/core/ids/id_generator.dart';
import 'package:expense_tracker_app/features/backup/data/local_backup_repository.dart';
import 'package:expense_tracker_app/features/backup/domain/backup_repository.dart';
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/profiles/presentation/profile_selector.dart';
import 'package:expense_tracker_app/features/transactions/data/local_transaction_repository.dart';
import 'package:expense_tracker_app/features/settings/data/local_settings_repository.dart';
import 'package:expense_tracker_app/features/profiles/presentation/welcome_view.dart';
import 'package:expense_tracker_app/features/schedules/data/local_schedule_repository.dart';
import 'package:expense_tracker_app/features/schedules/domain/transaction_schedule.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/presentation/transaction_scope_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class FakeFiles implements BackupFiles {
  String? picked;
  Object? pickError;
  bool saves = true;
  Object? saveError;
  String? savedName;
  String? savedContents;
  String? savedMimeType;

  @override
  Future<bool> save(
    String fileName,
    String contents, {
    required String mimeType,
  }) async {
    if (saveError case final error?) throw error;
    savedName = fileName;
    savedContents = contents;
    savedMimeType = mimeType;
    return saves;
  }

  @override
  Future<String?> pick({required Problem unreadable}) async {
    if (pickError case final error?) throw error;
    return picked;
  }
}

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
}

Future<void> createProfile(AppDatabase db, String name, {String id = 'a'}) =>
    LocalProfileRepository(db).create(
      LocalProfile(id: id, name: name, currencyCode: 'USD', currencyScale: 2),
    );

/// A backup of a "Travel" profile, with the same ID as the app's profile and
/// an automatic transaction that is due.
Future<String> travelBackup() async {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  try {
    await createProfile(db, 'Travel');
    await LocalScheduleRepository(db, UuidV7IdGenerator()).save(
      TransactionSchedule(
        id: 'rent',
        profileId: 'a',
        name: 'Rent',
        amountMinor: 100,
        type: TransactionType.expense,
        categoryId: 'housing',
        startDate: DateTime.now().subtract(const Duration(days: 1)),
        repeatUnit: RepeatUnit.once,
        automatic: true,
      ),
    );
    return await LocalBackupRepository(db).export(DateTime(2026, 12, 28));
  } finally {
    await db.close();
  }
}

/// A backup of a healthy "Travel" profile and a damaged "Broken" one.
Future<String> partlyDamagedBackup() async {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  try {
    await createProfile(db, 'Travel');
    await createProfile(db, 'Broken', id: 'b');
    final file = jsonDecode(
      await LocalBackupRepository(db).export(DateTime(2026, 12, 28)),
    ) as Map<String, dynamic>;
    final category = ((file['tables'] as Map)['categories'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((row) => row['profile_id'] == 'b');
    category['type'] = 'unknown';
    return jsonEncode(file);
  } finally {
    await db.close();
  }
}

void main() {
  late AppDatabase db;
  late FakeFiles files;
  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    files = FakeFiles();
  });
  tearDown(() => db.close());

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          backupFilesProvider.overrideWithValue(files),
        ],
        child: const ExpenseTrackerApp(),
      ),
    );
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }

  Future<void> tapSettingsRow(WidgetTester tester, String key) async {
    final row = find.byKey(Key(key));
    if (row.evaluate().isEmpty) {
      await tester.tap(find.byKey(const Key('dashboard-tab-3')));
      await settle(tester);
    }
    await tester.scrollUntilVisible(row, 200);
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await settle(tester);
  }

  Future<List<String>> names(WidgetTester tester) async => [
    for (final row in (await tester.runAsync(
      () => db.select(db.profiles).get(),
    ))!)
      row.name,
  ];

  testWidgets('file rows are grouped under Backup and Spreadsheet', (
    tester,
  ) async {
    await tester.runAsync(() => createProfile(db, 'Personal'));
    await open(tester);
    await tester.tap(find.text('Settings'));
    await settle(tester);

    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    final order = [
      top('Backup'),
      top('Back up data'),
      top('Restore backup'),
      top('Spreadsheet'),
      top('Export transactions'),
      top('Import transactions'),
    ];
    expect(order, [...order]..sort());
    await close(tester);
  });

  testWidgets('export saves a dated backup unless canceled', (tester) async {
    await tester.runAsync(() => createProfile(db, 'Personal'));
    await open(tester);

    files.saves = false;
    await tapSettingsRow(tester, 'export-backup');
    expect(find.text('Backup saved.'), findsNothing);

    files.saves = true;
    await tapSettingsRow(tester, 'export-backup');
    expect(find.text('Backup saved.'), findsOneWidget);
    expect(files.savedMimeType, 'application/json');
    expect(
      files.savedName,
      matches(r'^llamita-backup-\d{4}-\d{2}-\d{2}\.json$'),
    );
    // Read on another database: inspecting writes, and a write from runAsync to
    // the database the app is watching never completes in a widget test.
    final info = await tester.runAsync(() async {
      final other = AppDatabase.forTesting(NativeDatabase.memory());
      try {
        return await LocalBackupRepository(other).inspect(files.savedContents!);
      } finally {
        await other.close();
      }
    });
    expect(info!.profiles.single.name, 'Personal');
    await close(tester);
  });

  testWidgets(
    'a confirmed restore replaces the profile and starts over on Home',
    (tester) async {
      final backup = await tester.runAsync(travelBackup);
      await tester.runAsync(() => createProfile(db, 'Personal'));
      await open(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ProfileSelector)),
      );
      container.read(transactionScopeProvider('a').notifier).setQuery('old');

      // Canceling the picker, the choice or the confirmation keeps everything.
      final restore = find.widgetWithText(FilledButton, 'Restore');
      await tapSettingsRow(tester, 'restore-backup');
      expect(restore, findsNothing);
      files.picked = backup;
      await tapSettingsRow(tester, 'restore-backup');
      expect(find.textContaining('Backup of Dec 28, 2026'), findsOneWidget);
      expect(
        find.textContaining('Replaces "Personal" on this device'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      await tapSettingsRow(tester, 'restore-backup');
      await tester.tap(restore);
      await tester.pumpAndSettle();
      expect(find.text('Replace on this device?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(await names(tester), ['Personal']);

      await tapSettingsRow(tester, 'restore-backup');
      await tester.tap(restore);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Replace'));
      await settle(tester);
      await settle(tester);

      expect(await names(tester), ['Travel']);
      expect(find.text('Backup restored.'), findsOneWidget);
      expect(find.text('Edit profile'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(ProfileSelector),
          matching: find.text('Travel'),
        ),
        findsOneWidget,
      );
      expect(container.read(transactionScopeProvider('a')).filter.query, '');
      expect(
        await tester.runAsync(() => db.select(db.transactions).get()),
        hasLength(1),
      );
      await close(tester);
    },
  );

  testWidgets('a restore drops the Undo of an earlier deletion', (
    tester,
  ) async {
    files.picked = await tester.runAsync(travelBackup);
    await tester.runAsync(() async {
      await createProfile(db, 'Personal');
      await LocalTransactionRepository(db).save(
        FinancialTransaction(
          id: 'coffee',
          profileId: 'a',
          notes: 'Coffee',
          amountMinor: 100,
          type: TransactionType.expense,
          categoryId: 'groceries',
          occurredAt: DateTime.now(),
        ),
      );
    });
    await open(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-1')));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Coffee'), 100);
    await tester.drag(find.text('Coffee'), const Offset(-500, 0));
    await settle(tester);
    expect(find.text('Undo'), findsOneWidget);

    await tapSettingsRow(tester, 'restore-backup');
    await tester.tap(find.widgetWithText(FilledButton, 'Restore'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Replace'));
    await settle(tester);
    await settle(tester);

    expect(await names(tester), ['Travel']);
    expect(find.text('Undo'), findsNothing);
    await close(tester);
  });

  testWidgets('adding a profile keeps the current one and asks nothing more', (
    tester,
  ) async {
    files.picked = await tester.runAsync(travelBackup);
    await tester.runAsync(() => createProfile(db, 'Mine', id: 'mine'));
    await open(tester);
    await tapSettingsRow(tester, 'restore-backup');
    expect(find.textContaining('Adds a new profile'), findsOneWidget);

    final restore = find.widgetWithText(FilledButton, 'Restore');
    await tester.tap(find.byKey(const Key('restore-a')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(restore).onPressed, isNull);
    await tester.tap(find.byKey(const Key('restore-a')));
    await tester.pumpAndSettle();
    await tester.tap(restore);
    await settle(tester);
    await settle(tester);

    expect(await names(tester), unorderedEquals(['Mine', 'Travel']));
    expect(
      find.descendant(
        of: find.byType(ProfileSelector),
        matching: find.text('Mine'),
      ),
      findsOneWidget,
    );
    await close(tester);
  });

  testWidgets('the welcome screen restores without asking', (tester) async {
    files.picked = await tester.runAsync(travelBackup);
    await open(tester);
    await tester.ensureVisible(find.text('Restore backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore backup'));
    await settle(tester);
    await settle(tester);

    expect(find.byType(WelcomeView), findsNothing);
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(await names(tester), ['Travel']);
    await close(tester);
  });

  testWidgets('a rejected file is explained and changes nothing', (
    tester,
  ) async {
    await tester.runAsync(() => createProfile(db, 'Personal'));
    await open(tester);

    files.picked = '{}';
    await tapSettingsRow(tester, 'restore-backup');
    expect(
      find.text(
        'Could not restore the backup: '
        'This file is not a Llamita backup.',
      ),
      findsOneWidget,
    );
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(await names(tester), ['Personal']);
    await close(tester);
  });

  testWidgets('a damaged profile cannot be ticked', (tester) async {
    await tester.runAsync(() => createProfile(db, 'Personal', id: 'p'));
    files.picked = await tester.runAsync(partlyDamagedBackup);
    await open(tester);
    await tapSettingsRow(tester, 'restore-backup');

    expect(find.text('Damaged, cannot be restored'), findsOneWidget);
    final damaged = tester.widget<CheckboxListTile>(
      find.byKey(const Key('restore-b')),
    );
    expect(damaged.value, isFalse);
    expect(damaged.onChanged, isNull);

    await tester.tap(find.text('Restore'));
    await settle(tester);
    expect(await names(tester), unorderedEquals(['Personal', 'Travel']));
    expect(find.text('Backup restored.'), findsOneWidget);
    await close(tester);
  });

  Future<void> addTransactions(
    int count, {
    String profileId = 'a',
    String prefix = 'row',
  }) async {
    for (var i = 0; i < count; i++) {
      await LocalTransactionRepository(db).save(
        FinancialTransaction(
          id: '$prefix $i',
          profileId: profileId,
          notes: '$prefix $i',
          amountMinor: 100,
          type: TransactionType.expense,
          categoryId: 'groceries',
          // A day apart, so the rows span several months.
          occurredAt: DateTime(2025, 1, 1 + i),
        ),
      );
    }
  }

  Future<void> openOnSettingsTab(WidgetTester tester) async {
    await open(tester);
    await tester.tap(find.text('Settings'));
    await settle(tester);
  }

  testWidgets('CSV export saves all of the selected profile', (tester) async {
    await createProfile(db, 'Home/Work');
    await createProfile(db, 'Other', id: 'b');
    await LocalSettingsRepository(db).setActiveProfileId('a');
    await addTransactions(101);
    await addTransactions(1, profileId: 'b', prefix: 'other');
    await openOnSettingsTab(tester);
    await tapSettingsRow(tester, 'export-csv');

    expect(
      files.savedName,
      matches(r'^llamita-Home-Work-\d{4}-\d{2}-\d{2}\.csv$'),
    );
    expect(files.savedMimeType, 'text/csv');
    final rows = files.savedContents!.trimRight().split('\r\n').skip(1);
    expect(
      [for (final row in rows) row.split(',')[7]],
      [for (var i = 100; i >= 0; i--) 'row $i'],
    );
    expect(rows.first, contains(',Groceries,1.00,USD,No,'));
    expect(find.text('Exported 101 transactions.'), findsOneWidget);
    await close(tester);
  });

  testWidgets('CSV export shortens a long profile name in the file name', (
    tester,
  ) async {
    await createProfile(db, '${'a' * 49}\u{1F9FE}${'b' * 200}');
    await addTransactions(1);
    await openOnSettingsTab(tester);
    await tapSettingsRow(tester, 'export-csv');

    expect(files.savedName, startsWith('llamita-${'a' * 49}\u{1F9FE}-'));
    expect(files.savedName, isNot(contains('b')));
    await close(tester);
  });

  testWidgets('CSV export can be canceled, fail and be retried', (
    tester,
  ) async {
    await createProfile(db, 'Personal');
    await addTransactions(1);
    await openOnSettingsTab(tester);
    files.saves = false;
    await tapSettingsRow(tester, 'export-csv');
    expect(files.savedContents, isNotNull);
    expect(find.byType(SnackBar), findsNothing);

    files.saveError = StateError('No space left.');
    await tapSettingsRow(tester, 'export-csv');
    expect(
      find.text('Could not export the transactions: Please try again.'),
      findsOneWidget,
    );
    ScaffoldMessenger.of(tester.element(find.byType(SnackBar)))
        .removeCurrentSnackBar();
    await tester.pumpAndSettle();

    files
      ..saveError = null
      ..saves = true;
    await tapSettingsRow(tester, 'export-csv');
    expect(find.text('Exported 1 transaction.'), findsOneWidget);
    await close(tester);
  });

  testWidgets('CSV export of an empty profile opens no dialog', (tester) async {
    await createProfile(db, 'Personal');
    await openOnSettingsTab(tester);
    await tapSettingsRow(tester, 'export-csv');

    expect(find.text('No transactions to export.'), findsOneWidget);
    expect(files.savedName, isNull);
    await close(tester);
  });

  testWidgets('the welcome screen names the skipped profile', (tester) async {
    files.picked = await tester.runAsync(partlyDamagedBackup);
    await open(tester);
    await tester.ensureVisible(find.text('Restore backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore backup'));
    await settle(tester);

    expect(await names(tester), ['Travel']);
    expect(
      find.text('Backup restored without "Broken", which is damaged.'),
      findsOneWidget,
    );
    await close(tester);
  });

  String csv(List<String> rows) =>
      'Date,Time,Type,Category,Amount,Currency,Paid from savings,Notes,ID\r\n'
      '${rows.join('\r\n')}\r\n';

  String line(
    String id, {
    String date = '2025-01-01',
    String amount = '1.00',
    String category = 'Groceries',
  }) => '$date,00:00,Expense,$category,$amount,USD,No,row 0,$id';

  Future<List<Transaction>> active(WidgetTester tester) async => [
    for (final row in (await tester.runAsync(
      () => db.select(db.transactions).get(),
    ))!)
      if (row.deletedAt == null) row,
  ];

  /// Opens the import form for a file of [rows], with [existing] entries.
  Future<void> openImport(
    WidgetTester tester,
    List<String> rows, {
    int existing = 1,
  }) async {
    await createProfile(db, 'Personal');
    await addTransactions(existing);
    // Narrow screens show no tab labels, so the row opens its tab by key.
    await open(tester);
    files.picked = csv(rows);
    await tapSettingsRow(tester, 'import-csv');
  }

  Finder importButton() => find.widgetWithText(FilledButton, 'Import');

  Future<void> tapImport(WidgetTester tester) async {
    await tester.ensureVisible(importButton());
    await tester.pumpAndSettle();
    await tester.tap(importButton());
    await settle(tester);
    await settle(tester);
  }

  testWidgets('import adds the new rows of a file', (tester) async {
    await openImport(tester, [
      line('row 0', amount: '9.00'),
      line('', category: 'Pets'),
    ]);

    expect(find.text('2 transactions for "Personal".'), findsOneWidget);
    expect(
      find.text('1 new. The one already on this device stays as it is.'),
      findsOneWidget,
    );
    expect(find.textContaining('New categories: Pets.'), findsOneWidget);
    expect(find.textContaining('1 row without an ID'), findsOneWidget);
    expect(find.byKey(const Key('import-date-order')), findsNothing);
    await tapImport(tester);

    expect(find.text('Imported: 1 added.'), findsOneWidget);
    expect([
      for (final row in await active(tester)) row.amountMinor,
    ], unorderedEquals([100, 100]));
    await close(tester);
  });

  testWidgets('import replaces only after a confirmation', (tester) async {
    await openImport(tester, [line('row 0', amount: '9.00')], existing: 2);
    // Adding would change nothing.
    expect(tester.widget<FilledButton>(importButton()).onPressed, isNull);

    await tester.tap(find.byKey(const Key('import-replace')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('0 added, 1 changed, 1 deleted.'),
      findsOneWidget,
    );
    await tapImport(tester);
    expect(find.text('Replace transactions?'), findsOneWidget);
    expect(
      find.textContaining('0 added, 1 changed and 1 deleted'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(await active(tester), hasLength(2));

    await tapSettingsRow(tester, 'import-csv');
    await tester.tap(find.byKey(const Key('import-replace')));
    await tester.pumpAndSettle();
    await tapImport(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Replace'));
    await settle(tester);
    await settle(tester);

    expect(
      find.text('Imported: 0 added, 1 changed, 1 deleted.'),
      findsOneWidget,
    );
    expect((await active(tester)).single.amountMinor, 900);
    await close(tester);
  });

  testWidgets('import asks the date order only when the file leaves it open', (
    tester,
  ) async {
    await openImport(tester, [line('new', date: '3/5/2026')]);
    // The test device is American, so the month comes first.
    expect(find.text('Month first'), findsOneWidget);
    expect(find.text('3/5/2026 is read as Mar 5, 2026.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('import-date-order')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Day first: 3/5/2026 is May 3, 2026').last);
    await settle(tester);
    expect(find.text('3/5/2026 is read as May 3, 2026.'), findsOneWidget);
    await tapImport(tester);

    final added = (await active(tester))
        .singleWhere((row) => row.transactionId == 'new');
    expect(
      fromWallClockMillis(added.occurredAt).toLocal(),
      DateTime(2026, 5, 3),
    );
    await close(tester);
  });

  testWidgets('a file that cannot be read is explained', (tester) async {
    await openImport(tester, [line('new', amount: 'x')]);

    expect(
      find.textContaining('Could not import the transactions: Row 2: '),
      findsOneWidget,
    );
    expect(importButton(), findsNothing);
    expect(await active(tester), hasLength(1));
    await close(tester);
  });

  testWidgets('an import drops the Undo of an earlier deletion', (
    tester,
  ) async {
    await createProfile(db, 'Personal');
    await LocalTransactionRepository(db).save(
      FinancialTransaction(
        id: 'coffee',
        profileId: 'a',
        notes: 'Coffee',
        amountMinor: 100,
        type: TransactionType.expense,
        categoryId: 'groceries',
        occurredAt: DateTime.now(),
      ),
    );
    await open(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-1')));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Coffee'), 100);
    await tester.drag(find.text('Coffee'), const Offset(-500, 0));
    await settle(tester);
    expect(find.text('Undo'), findsOneWidget);

    files.picked = csv([line('new')]);
    await tapSettingsRow(tester, 'import-csv');
    expect(find.text('Undo'), findsNothing);
    await close(tester);
  });

  testWidgets('the import form fits a narrow screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await openImport(tester, [
      line('', date: '3/5/2026', category: 'A rather long new category name'),
    ]);
    await tapImport(tester);

    expect(tester.takeException(), isNull);
    expect(await active(tester), hasLength(2));
    await close(tester);
  });
}
