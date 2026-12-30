import 'dart:convert';

import 'package:drift/native.dart';
import 'package:expense_tracker_app/app/expense_tracker_app.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/core/database/app_database.dart'
    hide TransactionSchedule;
import 'package:expense_tracker_app/core/ids/id_generator.dart';
import 'package:expense_tracker_app/features/backup/data/local_backup_repository.dart';
import 'package:expense_tracker_app/features/backup/domain/backup_repository.dart';
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/profiles/presentation/profile_selector.dart';
import 'package:expense_tracker_app/features/transactions/data/local_transaction_repository.dart';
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
  String? savedName;
  String? savedContents;

  @override
  Future<bool> save(String fileName, String contents) async {
    savedName = fileName;
    savedContents = contents;
    return saves;
  }

  @override
  Future<String?> pick() async {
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

  Future<void> tapProfileRow(WidgetTester tester, String key) async {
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

  testWidgets('export saves a dated backup unless canceled', (tester) async {
    await tester.runAsync(() => createProfile(db, 'Personal'));
    await open(tester);

    files.saves = false;
    await tapProfileRow(tester, 'export-backup');
    expect(find.text('Backup saved.'), findsNothing);

    files.saves = true;
    await tapProfileRow(tester, 'export-backup');
    expect(find.text('Backup saved.'), findsOneWidget);
    expect(
      files.savedName,
      matches(r'^expense-tracker-backup-\d{4}-\d{2}-\d{2}\.json$'),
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
      await tapProfileRow(tester, 'restore-backup');
      expect(restore, findsNothing);
      files.picked = backup;
      await tapProfileRow(tester, 'restore-backup');
      expect(find.textContaining('Backup of Dec 28, 2026'), findsOneWidget);
      expect(
        find.textContaining('Replaces "Personal" on this device'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      await tapProfileRow(tester, 'restore-backup');
      await tester.tap(restore);
      await tester.pumpAndSettle();
      expect(find.text('Replace on this device?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(await names(tester), ['Personal']);

      await tapProfileRow(tester, 'restore-backup');
      await tester.tap(restore);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Replace'));
      await settle(tester);
      await settle(tester);

      expect(await names(tester), ['Travel']);
      expect(find.text('Backup restored.'), findsOneWidget);
      expect(find.text('Profile & settings'), findsNothing);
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

    await tapProfileRow(tester, 'restore-backup');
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
    await tapProfileRow(tester, 'restore-backup');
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
    await tapProfileRow(tester, 'restore-backup');
    expect(
      find.text(
        'Could not restore the backup: '
        'This file is not an Expense Tracker backup.',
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
    await tapProfileRow(tester, 'restore-backup');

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
}
