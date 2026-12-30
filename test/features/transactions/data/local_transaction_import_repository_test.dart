import 'package:drift/native.dart';
import 'package:expense_tracker_app/core/database/app_database.dart';
import 'package:expense_tracker_app/core/database/wall_clock.dart';
import 'package:expense_tracker_app/core/ids/id_generator.dart';
import 'package:expense_tracker_app/features/profiles/data/local_category_repository.dart';
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/category.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/savings/data/local_savings_repository.dart';
import 'package:expense_tracker_app/features/transactions/data/local_transaction_import_repository.dart';
import 'package:expense_tracker_app/features/transactions/data/local_transaction_repository.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/domain/transaction_import.dart';
import 'package:flutter_test/flutter_test.dart';

const _header =
    'Date,Time,Type,Category,Amount,Currency,Paid from savings,Notes,ID\n';

String _line(
  String id, {
  String date = '2026-03-05',
  String time = '09:07',
  String type = 'Expense',
  String category = 'Groceries',
  String amount = '10.00',
  String notes = '',
}) => '$date,$time,$type,$category,$amount,USD,No,$notes,$id\n';

void main() {
  late AppDatabase db;
  late LocalTransactionImportRepository imports;
  late LocalTransactionRepository transactions;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    imports = LocalTransactionImportRepository(
      db,
      UuidV7IdGenerator(),
      now: () => DateTime(2026, 6, 15),
    );
    transactions = LocalTransactionRepository(
      db,
      now: () => DateTime(2026, 6, 15),
    );
    for (final id in ['a', 'b']) {
      await LocalProfileRepository(db).create(
        LocalProfile(id: id, name: id, currencyCode: 'USD', currencyScale: 2),
      );
    }
  });
  tearDown(() => db.close());

  Future<void> add(
    String id, {
    String profileId = 'a',
    DateTime? at,
    int amount = 1000,
    TransactionType type = TransactionType.expense,
    String categoryId = 'groceries',
  }) => transactions.save(
    FinancialTransaction(
      id: id,
      profileId: profileId,
      amountMinor: amount,
      type: type,
      categoryId: categoryId,
      occurredAt: at ?? DateTime(2026, 3, 5, 9, 7, 42),
    ),
  );

  Future<Map<String, Transaction>> rows([String profileId = 'a']) async => {
    for (final row in await (db.select(
      db.transactions,
    )..where((row) => row.profileId.equals(profileId))).get())
      row.transactionId: row,
  };

  Future<ImportChanges> run(
    String lines,
    ImportMode mode, {
    bool dayFirst = true,
  }) => imports.import('a', '$_header$lines', mode: mode, dayFirst: dayFirst);

  test('adding writes only the rows the profile does not have', () async {
    await add('kept');
    await add('gone');
    await transactions.delete(profileId: 'a', transactionId: 'gone');
    final file =
        '${_line('kept', amount: '99.00')}${_line('gone', notes: 'back')}'
        '${_line('new')}';
    final preview = await imports.preview('a', '$_header$file', dayFirst: true);
    expect(preview.transactions, 3);
    expect(preview.onDevice, 1);
    expect(preview.add.added, 2);

    expect((await run(file, ImportMode.add)).added, 2);
    var all = await rows();
    expect(all['kept']!.amountMinor, 1000);
    expect(all['kept']!.localRevision, 1);
    expect(all['gone']!.deletedAt, isNull);
    expect(all['gone']!.notes, 'back');
    expect(all['gone']!.localRevision, 3);
    expect(all['new']!.isSynced, 0);

    expect((await run(file, ImportMode.add)).isEmpty, isTrue);
    all = await rows();
    expect(all, hasLength(3));
    expect(all['new']!.localRevision, 1);
  });

  test('adds a row without an ID every time', () async {
    expect((await run(_line(''), ImportMode.add)).added, 1);
    expect((await run(_line(''), ImportMode.add)).added, 1);
    expect(await rows(), hasLength(2));
  });

  test('replacing makes the transactions match the file', () async {
    await add('same');
    await add('edited');
    await add('removed');
    await add('other', profileId: 'b');
    final before = await rows();
    final file =
        '${_line('same')}${_line('edited', amount: '25.00', time: '09:07')}'
        '${_line('new')}';
    final preview = await imports.preview('a', '$_header$file', dayFirst: true);

    final written = await run(file, ImportMode.replace);
    for (final changes in [preview.replace, written]) {
      expect((changes.added, changes.changed, changes.deleted), (1, 1, 1));
    }
    final all = await rows();
    expect(all['same'], before['same']);
    expect(all['edited']!.amountMinor, 2500);
    // The same minute keeps the stored seconds.
    expect(all['edited']!.occurredAt, before['edited']!.occurredAt);
    expect(all['edited']!.localRevision, 2);
    expect(all['edited']!.createdAt, before['edited']!.createdAt);
    expect(all['removed']!.deletedAt, isNotNull);
    expect(all['removed']!.localRevision, 2);
    expect(all['removed']!.isSynced, 0);
    expect((await rows('b'))['other']!.deletedAt, isNull);
  });

  test('replacing stores a changed time', () async {
    await add('moved');
    await run(_line('moved', time: '10:00'), ImportMode.replace);
    expect(
      (await rows())['moved']!.occurredAt,
      toWallClockMillis(DateTime(2026, 3, 5, 10)),
    );
  });

  test('leaves automatic savings to the app and recalculates them', () async {
    await LocalSavingsRepository(db)
        .setAutoSavings('a', true, DateTime(2026, 3));
    await add(
      'pay',
      type: TransactionType.income,
      categoryId: 'salary',
      amount: 5000,
      at: DateTime(2026, 3, 1),
    );
    Future<Transaction> generated() async =>
        (await rows()).values.singleWhere((row) => row.savingsMonth != null);
    final saved = await generated();
    expect(saved.amountMinor, 5000);

    final file =
        '${_line('pay', type: 'Income', category: 'Salary', amount: '80.00', date: '2026-03-01', time: '00:00')}'
        '${_line(saved.transactionId, amount: '1.00')}'
        '${_line('', type: 'Savings', category: 'Unused money')}';
    final preview = await imports.preview('a', '$_header$file', dayFirst: true);
    expect(preview.transactions, 1);
    expect(preview.unusedMoney, 2);

    final written = await run(file, ImportMode.replace);
    expect((written.changed, written.deleted), (1, 0));
    final after = await generated();
    expect(after.transactionId, saved.transactionId);
    expect(after.amountMinor, 8000);
    expect(after.deletedAt, isNull);
  });

  test('matches categories by name and creates the missing ones', () async {
    final categories = LocalCategoryRepository(db);
    await categories.setArchived(
      profileId: 'a',
      categoryId: 'housing',
      archived: true,
    );
    final file =
        '${_line('old', category: ' housing ')}'
        '${_line('pet', category: 'Pets')}${_line('pet2', category: 'pets')}'
        '${_line('gift', type: 'Income', category: 'Pets')}';

    final written = await run(file, ImportMode.add);
    expect(written.newCategories, ['Pets', 'Pets']);
    final all = await rows();
    expect(all['old']!.categoryId, 'housing');
    expect(all['pet']!.categoryId, all['pet2']!.categoryId);
    final created = (await categories.watchCategories('a').first)
        .where((category) => category.name == 'Pets')
        .toList();
    expect(created, hasLength(2));
    final expense = created.singleWhere(
      (category) => category.type == TransactionType.expense,
    );
    expect(expense.defaultBudgetBucket, 'wants');
    expect(expense.iconKey, 'category');
    expect(expense.id, all['pet']!.categoryId);
  });

  test('an entry keeps its own category among two of one name', () async {
    await LocalCategoryRepository(db).save(
      'a',
      const TransactionCategory(
        id: 'twin',
        name: 'Groceries',
        type: TransactionType.expense,
        iconKey: 'category',
        colorArgb: 0xFF93B7E0,
        defaultBudgetBucket: 'needs',
      ),
    );
    await add('mine', categoryId: 'twin');
    expect((await run(_line('mine'), ImportMode.replace)).isEmpty, isTrue);
    expect((await rows())['mine']!.categoryId, 'twin');
  });

  test('a failure changes nothing', () async {
    await add('keep');
    await db.customStatement(
      "CREATE TRIGGER refuse BEFORE INSERT ON transactions "
      "WHEN NEW.transaction_id = 'bad' "
      "BEGIN SELECT RAISE(ABORT, 'refused'); END",
    );
    final count = (await db.select(db.categories).get()).length;
    await expectLater(
      run(
        '${_line('new', category: 'Pets')}${_line('bad')}',
        ImportMode.replace,
      ),
      throwsA(anything),
    );
    expect((await rows()).keys, ['keep']);
    expect((await rows())['keep']!.deletedAt, isNull);
    expect(await db.select(db.categories).get(), hasLength(count));
  });
}
