import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/features/profiles/data/local_category_repository.dart';
import 'package:drift/native.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/database/app_database.dart'
    hide BudgetBucket, TransactionSchedule;
import 'package:expense_tracker_app/core/ids/id_generator.dart';
import 'package:expense_tracker_app/features/budgets/data/local_budget_repository.dart';
import 'package:expense_tracker_app/features/budgets/domain/budget_rule.dart';
import 'package:expense_tracker_app/features/budgets/presentation/budget_dialog.dart';
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_editor_dialog.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_manager_page.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_avatar.dart';
import 'package:expense_tracker_app/features/schedules/data/local_schedule_repository.dart';
import 'package:expense_tracker_app/features/schedules/domain/transaction_schedule.dart';
import 'package:expense_tracker_app/features/transactions/data/local_transaction_repository.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/core/widgets/app_dropdown.dart';
import 'package:expense_tracker_app/core/widgets/date_field.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_tracker_app/features/profiles/domain/category.dart';

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
}

const profile = LocalProfile(
  id: 'a',
  name: 'Personal',
  currencyCode: 'USD',
  currencyScale: 2,
);

void main() {
  late AppDatabase db;
  late LocalProfileRepository profiles;
  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    profiles = LocalProfileRepository(db);
    await profiles.create(profile);
  });
  tearDown(() => db.close());

  Future<void> open(WidgetTester tester, Widget dialog) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () =>
                    showDialog<void>(context: context, builder: (_) => dialog),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await settle(tester);
  }

  testWidgets(
    'Groups categories by type, sorts names and puts archived categories last',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(() async {
        await LocalCategoryRepository(db).save(
          'a',
          const TransactionCategory(
            id: 'alpha',
            name: 'alpha income',
            type: TransactionType.income,
            iconKey: 'payments',
            colorArgb: 0xFF93B7E0,
            defaultBudgetBucket: null,
          ),
        );
        await LocalCategoryRepository(db)
            .setArchived(profileId: 'a', categoryId: 'salary', archived: true);
        await LocalCategoryRepository(db)
            .setArchived(profileId: 'a', categoryId: 'dining', archived: true);
      });
      await open(tester, const CategoryManagerPage(profile: profile));
      expect(find.text('Salary'), findsNothing);
      expect(find.text('Dining out'), findsNothing);
      await tester.tap(find.text('Show archived'));
      await settle(tester);
      final rows = tester
          .widgetList<ListTile>(
            find.ancestor(
              of: find.byType(CategoryAvatar),
              matching: find.byType(ListTile),
            ),
          )
          .toList();
      expect(rows.map((row) => (row.title! as Text).data).toList(), [
        'alpha income',
        'Other income',
        'Entertainment',
        'Groceries',
        'Housing',
        'Other expense',
        'Transport',
        'Emergency fund',
        'Investments',
        'Retirement',
        'Unused money',
        'Salary',
        'Dining out',
      ]);
      expect(find.text('Archived'), findsOneWidget);
      for (final group in [
        'active-income',
        'active-expense',
        'active-savings',
        'archived-income',
        'archived-expense',
      ]) {
        expect(find.byKey(ValueKey('category-group-$group')), findsOneWidget);
      }
      // The row's outer icons sit at the same distance from its edges.
      final tile = find.byKey(const ValueKey('managed-category-alpha'));
      Finder inTile(Finder finder) =>
          find.descendant(of: tile, matching: finder);
      expect(
        tester.getRect(tile).right -
            tester.getRect(inTile(find.byIcon(Icons.archive_outlined))).right,
        tester.getRect(inTile(find.byType(CategoryAvatar))).left -
            tester.getRect(tile).left,
      );
      for (final row in rows) {
        expect(row.leading, isA<CategoryAvatar>());
        expect(
          row.subtitle == null ||
              const ['Needs', 'Wants'].contains((row.subtitle! as Text).data),
          isTrue,
        );
      }

      // One card per category: active ones tinted with readable text and
      // icons, archived ones plain.
      Finder cardOf(String id) => find.ancestor(
        of: find.byKey(ValueKey('managed-category-$id')),
        matching: find.byType(Card),
      );
      Color colorOf(String id, Finder finder) {
        final text = find.descendant(
          of: find.descendant(of: cardOf(id), matching: finder),
          matching: find.byType(RichText),
        );
        return tester.widget<RichText>(text).text.style!.color!;
      }

      final theme = Theme.of(tester.element(cardOf('groceries')));
      final body = theme.textTheme.bodyLarge!.color!;
      final muted = theme.colorScheme.onSurfaceVariant;
      expect(body, isNot(muted));
      final groceries = tester.widget<CategoryAvatar>(
        find.descendant(
          of: cardOf('groceries'),
          matching: find.byType(CategoryAvatar),
        ),
      );
      expect(
        tester.widget<Card>(cardOf('groceries')).color,
        CategoryAvatar.rowTint(theme.colorScheme, groceries.colorArgb),
      );
      expect(tester.widget<Card>(cardOf('dining')).color, isNull);
      expect(
        tester.getRect(cardOf('housing')).top -
            tester.getRect(cardOf('groceries')).bottom,
        8,
      );
      expect(colorOf('groceries', find.text('Needs')), body);
      expect(colorOf('groceries', find.byIcon(Icons.edit_outlined)), body);
      expect(colorOf('groceries', find.byIcon(Icons.archive_outlined)), body);
      expect(colorOf('dining', find.text('Wants')), muted);
      expect(colorOf('dining', find.byIcon(Icons.unarchive_outlined)), muted);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Archives, restores and deletes categories after their transactions are deleted',
    (tester) async {
      await tester.runAsync(() async {
        final transactions = LocalTransactionRepository(db);
        await transactions.save(
          FinancialTransaction(
            id: 'tx',
            profileId: 'a',
            amountMinor: 500,
            type: TransactionType.expense,
            categoryId: 'dining',
            occurredAt: DateTime.utc(2026, 10, 10),
          ),
        );
        await transactions.delete(profileId: 'a', transactionId: 'tx');
      });
      await open(tester, const CategoryManagerPage(profile: profile));
      await tester.tap(find.byTooltip('Archive Dining out'));
      await settle(tester);
      await tester.tap(find.text('Archive'));
      await settle(tester);
      expect(find.text('Dining out'), findsNothing);
      await tester.tap(find.text('Show archived'));
      await settle(tester);
      await tester.scrollUntilVisible(find.text('Dining out'), 200);
      expect(find.text('Dining out'), findsOneWidget);
      await tester.tap(find.byTooltip('Restore Dining out'));
      await settle(tester);
      await tester.scrollUntilVisible(
        find.byTooltip('Archive Dining out'),
        -200,
      );
      await tester.ensureVisible(find.byTooltip('Archive Dining out'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Archive Dining out'));
      await settle(tester);
      await tester.tap(find.text('Archive'));
      await settle(tester);
      await tester.scrollUntilVisible(
        find.byTooltip('Delete Dining out permanently'),
        200,
      );
      await tester.ensureVisible(
        find.byTooltip('Delete Dining out permanently'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete Dining out permanently'));
      await settle(tester);
      final confirm = find.widgetWithText(FilledButton, 'Delete permanently');
      expect(
        tester
            .widget<FilledButton>(confirm)
            .style
            ?.backgroundColor
            ?.resolve({}),
        Theme.of(tester.element(confirm)).colorScheme.error,
      );
      await tester.tap(confirm);
      await settle(tester);
      expect(find.text('Dining out'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );

  for (final completed in [true, false]) {
    testWidgets('${completed ? 'A completed' : 'An unfinished'} schedule '
        '${completed ? 'is deleted with its category' : 'keeps its category'}', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final schedules = LocalScheduleRepository(db, UuidV7IdGenerator());
        await schedules.save(
          TransactionSchedule(
            id: 'course',
            profileId: 'a',
            name: 'Course',
            amountMinor: 100,
            type: TransactionType.expense,
            categoryId: 'dining',
            startDate: DateTime(2026, 1, 1),
            repeatUnit: RepeatUnit.once,
          ),
        );
        if (completed) {
          await schedules.postOrSkip(
            profileId: 'a',
            scheduleId: 'course',
            expectedIndex: 0,
            now: DateTime(2026, 1, 1),
            skip: true,
          );
        }
        await LocalCategoryRepository(db)
            .setArchived(profileId: 'a', categoryId: 'dining', archived: true);
      });
      await open(tester, const CategoryManagerPage(profile: profile));
      await tester.tap(find.text('Show archived'));
      await settle(tester);
      final delete = find.byTooltip(
        completed
            ? 'Delete Dining out permanently'
            : 'Transactions or unfinished schedules prevent permanent deletion',
      );
      await tester.scrollUntilVisible(delete, 200);
      await tester.ensureVisible(delete);
      await tester.pumpAndSettle();
      await tester.tap(delete);
      await settle(tester);
      if (completed) {
        expect(
          find.textContaining(
            'Its completed schedules will also be deleted: Course. ',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Delete permanently'));
        await settle(tester);
        expect(find.text('Dining out'), findsNothing);
      } else {
        expect(find.text('Delete category permanently?'), findsNothing);
      }
      expect(
        await tester.runAsync(() => db.select(db.transactionSchedules).get()),
        hasLength(completed ? 0 : 1),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  }

  BudgetRule budget(int month, List<int> bps) => BudgetRule(
    id: 'budget-$month',
    profileId: 'a',
    name: 'Monthly',
    month: DateTime(2026, month),
    buckets: [
      BudgetBucket(id: 'needs', name: 'Needs', allocationBps: bps[0]),
      BudgetBucket(id: 'wants', name: 'Wants', allocationBps: bps[1]),
      BudgetBucket(id: 'savings', name: 'Savings', allocationBps: bps[2]),
    ],
  );
  Map<String, int> allocations(BudgetRule rule) => {
    for (final bucket in rule.buckets) bucket.id: bucket.allocationBps,
  };

  for (final editing in [false, true]) {
    testWidgets(
      '${editing ? 'Editing' : 'Creating'} a budget sets only percentages',
      (tester) async {
        tester.platformDispatcher.localeTestValue = const Locale('de', 'DE');
        addTearDown(tester.platformDispatcher.clearLocaleTestValue);
        final budgets = LocalBudgetRepository(db);
        final existing = editing ? budget(10, [5000, 3000, 2000]) : null;
        if (existing != null) {
          await tester.runAsync(() => budgets.save(existing));
        }
        await open(
          tester,
          BudgetDialog(
            profileId: 'a',
            month: DateTime(2026, 10),
            existing: existing,
          ),
        );
        expect(find.byType(TextField), findsNWidgets(3));
        expect(find.byType(AppDropdown<String>), findsNothing);
        expect(find.textContaining('Using the budget from'), findsNothing);
        final needs = find.widgetWithText(TextField, 'Needs (%)');
        String text() => tester.widget<TextField>(needs).controller!.text;
        expect(text(), '50');
        // Separators are dropped: percentages are whole numbers.
        await tester.enterText(needs, '٦,٠.');
        expect(text(), '60');
        await tester.tap(find.text('Save budget'));
        await settle(tester);
        expect(find.textContaining('Could not save budget:'), findsOneWidget);
        expect(
          await tester.runAsync(() => budgets.watchBudgets('a').first),
          hasLength(editing ? 1 : 0),
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Wants (%)'),
          '۲۰',
        );
        await tester.tap(find.text('Save budget'));
        await settle(tester);
        expect(find.text('Monthly budget'), findsNothing);
        final saved = (await tester.runAsync(
          () => budgets.watchBudgets('a').first,
        ))!.single;
        expect(allocations(saved), {
          'needs': 6000,
          'wants': 2000,
          'savings': 2000,
        });
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );
  }

  testWidgets('A double tap on Save budget closes only the form', (
    tester,
  ) async {
    // Editing keeps the ID, so the repository accepts a second save too.
    final existing = budget(10, [6000, 3000, 1000]);
    await tester.runAsync(() => LocalBudgetRepository(db).save(existing));
    await open(
      tester,
      BudgetDialog(
        profileId: 'a',
        month: DateTime(2026, 10),
        existing: existing,
      ),
    );
    await tester.tap(find.text('Save budget'));
    await tester.tap(find.text('Save budget'));
    await settle(tester);
    expect(find.text('Open'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('Prefills a new month from an earlier budget', (tester) async {
    final budgets = LocalBudgetRepository(db);
    final template = budget(9, [6000, 3000, 1000]);
    await tester.runAsync(() => budgets.save(template));
    await open(
      tester,
      BudgetDialog(
        profileId: 'a',
        month: DateTime(2026, 10),
        template: template,
      ),
    );
    expect(
      find.text(
        'Using the budget from September 2026. Changes apply from October 2026.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Save budget'));
    await settle(tester);
    final saved = await tester.runAsync(() => budgets.watchBudgets('a').first);
    expect(saved, hasLength(2));
    expect(saved!.last.id, isNot(template.id));
    expect(saved.last.month, DateTime(2026, 10));
    expect(allocations(saved.last), allocations(template));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'Archive warning names only unfinished schedules using the category',
    (tester) async {
      await tester.runAsync(() async {
        final schedules = LocalScheduleRepository(db, UuidV7IdGenerator());
        for (final (id, category) in [
          ('Pizza night', 'dining'),
          ('Finished meal', 'dining'),
          ('Food box', 'groceries'),
        ]) {
          await schedules.save(
            TransactionSchedule(
              id: id,
              profileId: 'a',
              name: id,
              amountMinor: 100,
              type: TransactionType.expense,
              categoryId: category,
              startDate: DateTime(2026, 1, 1),
              repeatUnit: RepeatUnit.once,
            ),
          );
        }
        await schedules.postOrSkip(
          profileId: 'a',
          scheduleId: 'Finished meal',
          expectedIndex: 0,
          now: DateTime(2026, 1, 1),
          skip: true,
        );
        await schedules.setPaused(
          profileId: 'a',
          scheduleId: 'Pizza night',
          paused: true,
        );
      });
      await open(tester, const CategoryManagerPage(profile: profile));
      await tester.tap(find.byTooltip('Archive Dining out'));
      await settle(tester);
      expect(
        find.textContaining('Used by schedules: Pizza night. '),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      await tester.ensureVisible(find.byTooltip('Archive Entertainment'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Archive Entertainment'));
      await settle(tester);
      expect(find.text('Archive "Entertainment"?'), findsOneWidget);
      expect(find.textContaining('Used by schedules'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );

  testWidgets('A failed save shows its error without scrolling', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(
      () => db.customStatement(
        'CREATE TRIGGER fail_save BEFORE INSERT ON categories '
        "BEGIN SELECT RAISE(ABORT, 'nope'); END",
      ),
    );

    await open(tester, const CategoryEditorDialog(profile: profile));
    await tester.enterText(find.byType(TextField).first, 'Coffee');
    await tester.tap(find.text('Save category'));
    await settle(tester);

    expect(
      find.textContaining('Could not save category').hitTestable(),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('The monthly limit is checked, stored, prefilled and dropped', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final limit = find.widgetWithText(TextField, 'Monthly limit (USD)');
    Future<TransactionCategory> stored() async => (await tester.runAsync(
      () => LocalCategoryRepository(db).watchCategories('a').first,
    ))!.singleWhere((category) => category.name == 'Coffee');
    Future<void> save() async {
      await tester.tap(find.text('Save category'));
      await settle(tester);
    }

    await open(tester, const CategoryEditorDialog(profile: profile));
    await tester.enterText(find.byType(TextField).first, 'Coffee');
    await tester.enterText(limit, '0');
    await save();
    expect(
      find.text('Enter an amount above zero, or leave empty.'),
      findsOneWidget,
    );
    await tester.enterText(limit, '12.50');
    await save();
    final created = await stored();
    expect(created.monthlyLimitMinor, 1250);

    await open(
      tester,
      CategoryEditorDialog(profile: profile, category: created),
    );
    expect(tester.widget<TextField>(limit).controller!.text, '12.50');
    await tester.tap(find.byType(AppDropdown<TransactionType>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Income').last);
    await tester.pumpAndSettle();
    expect(limit, findsNothing);
    await save();
    expect((await stored()).monthlyLimitMinor, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('A savings goal and its date are checked, stored and cleared', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final goal = find.widgetWithText(TextField, 'Savings goal (USD)');
    final date = find.byType(DateField);
    Future<TransactionCategory> stored() async => (await tester.runAsync(
      () => LocalCategoryRepository(db).watchCategories('a').first,
    ))!.singleWhere((category) => category.name == 'Trip');
    Future<void> save() async {
      await tester.tap(find.text('Save category'));
      await settle(tester);
    }

    Future<void> chooseType(String label) async {
      await tester.tap(find.byType(AppDropdown<TransactionType>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    Future<void> pickToday() async {
      await tester.tap(date);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    await open(tester, const CategoryEditorDialog(profile: profile));
    await tester.enterText(find.byType(TextField).first, 'Trip');
    expect(goal, findsNothing);
    await chooseType('Savings');
    await pickToday();
    await save();
    expect(
      find.text('Enter a goal amount, or clear the date.'),
      findsOneWidget,
    );
    await tester.enterText(goal, '0');
    await save();
    expect(
      find.text('Enter an amount above zero, or leave empty.'),
      findsOneWidget,
    );
    await tester.enterText(goal, '12.50');
    await save();
    final created = await stored();
    expect(created.goalMinor, 1250);
    final now = DateTime.now();
    expect(created.goalDate, DateTime.utc(now.year, now.month, now.day));

    await open(
      tester,
      CategoryEditorDialog(profile: profile, category: created),
    );
    expect(tester.widget<TextField>(goal).controller!.text, '12.50');
    await tester.tap(find.byTooltip('Clear date'));
    await tester.pumpAndSettle();
    await save();
    expect((await stored()).goalDate, isNull);
    expect((await stored()).goalMinor, 1250);

    await open(
      tester,
      CategoryEditorDialog(profile: profile, category: await stored()),
    );
    await chooseType('Income');
    expect(goal, findsNothing);
    expect(date, findsNothing);
    await save();
    expect((await stored()).goalMinor, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('A name taken within the type is rejected on the field', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = LocalCategoryRepository(db);
    await tester.runAsync(
      () => repository.setArchived(
        profileId: 'a',
        categoryId: 'dining',
        archived: true,
      ),
    );
    Future<List<TransactionCategory>> named(String name) async => [
      for (final category in (await tester.runAsync(
        () => repository.watchCategories('a').first,
      ))!)
        if (category.name.toLowerCase() == name.toLowerCase()) category,
    ];
    final name = find.widgetWithText(TextField, 'Category name');
    Future<void> submit(String text) async {
      await tester.enterText(name, text);
      await tester.tap(find.text('Save category'));
      await settle(tester);
    }

    const taken = 'A category with this name already exists.';
    await open(tester, const CategoryEditorDialog(profile: profile));
    await submit(' groceries ');
    expect(tester.widget<TextField>(name).decoration!.errorText, taken);
    expect(await named('Groceries'), hasLength(1));

    await submit('DINING OUT');
    expect(
      find.text(
        'An archived category has this name. Restore it or choose another name.',
      ),
      findsOneWidget,
    );
    expect(await named('Dining out'), hasLength(1));

    // Salary is an income category, so an expense may share the name.
    await submit('Salary');
    expect(find.text('New category'), findsNothing);
    expect(await named('Salary'), hasLength(2));
  });

  testWidgets('A double tap on Save adds one category', (tester) async {
    await open(tester, const CategoryEditorDialog(profile: profile));
    await tester.enterText(
      find.widgetWithText(TextField, 'Category name'),
      'Coffee',
    );
    await tester.tap(find.text('Save category'));
    await tester.tap(find.text('Save category'));
    await settle(tester);
    final categories = (await tester.runAsync(
      () => LocalCategoryRepository(db).watchCategories('a').first,
    ))!;
    expect(
      categories.where((category) => category.name == 'Coffee'),
      hasLength(1),
    );
    expect(find.text('Open'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('A category name stops at 30 characters', (tester) async {
    await open(tester, const CategoryEditorDialog(profile: profile));
    final name = find.widgetWithText(TextField, 'Category name');
    await tester.enterText(name, 'a' * 40);
    expect(tester.widget<TextField>(name).controller!.text, 'a' * 30);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('An existing duplicate stays editable until renamed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const duplicate = TransactionCategory(
      id: 'duplicate',
      name: 'Groceries',
      type: TransactionType.expense,
      iconKey: 'grocery',
      colorArgb: 0xFF93B7E0,
      defaultBudgetBucket: 'needs',
    );
    final repository = LocalCategoryRepository(db);
    await tester.runAsync(() => repository.save('a', duplicate));

    await open(
      tester,
      const CategoryEditorDialog(profile: profile, category: duplicate),
    );
    await tester.tap(find.byKey(const ValueKey('category-icon-pets')));
    await tester.tap(find.text('Save category'));
    await settle(tester);

    expect(find.text('Edit category'), findsNothing);
    final stored = (await tester.runAsync(
      () => repository.watchCategories('a').first,
    ))!.singleWhere((category) => category.id == 'duplicate');
    expect(stored.iconKey, 'pets');

    await open(
      tester,
      CategoryEditorDialog(profile: profile, category: stored),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Category name'),
      'Transport',
    );
    await tester.tap(find.text('Save category'));
    await settle(tester);
    expect(
      find.text('A category with this name already exists.'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
