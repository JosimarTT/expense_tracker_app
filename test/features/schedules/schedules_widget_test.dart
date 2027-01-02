import 'package:clock/clock.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/features/profiles/data/local_category_repository.dart';
import 'package:drift/native.dart';
import 'package:expense_tracker_app/app/expense_tracker_app.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/app/theme/app_colors.dart';
import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/database/app_database.dart'
    hide TransactionSchedule;
import 'package:expense_tracker_app/core/ids/id_generator.dart';
import 'package:expense_tracker_app/core/widgets/date_field.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_avatar.dart';
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/schedules/data/local_schedule_repository.dart';
import 'package:expense_tracker_app/features/schedules/domain/transaction_schedule.dart';
import 'package:expense_tracker_app/features/schedules/presentation/due_entries_card.dart';
import 'package:expense_tracker_app/features/schedules/presentation/due_entries_dialog.dart';
import 'package:expense_tracker_app/features/schedules/presentation/schedules_page.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

const personal = LocalProfile(
  id: 'a',
  name: 'Personal',
  currencyCode: 'USD',
  currencyScale: 2,
);

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

/// Picks [action] from the menu of the only schedule on the page.
Future<void> choose(WidgetTester tester, String action) async {
  final menu = find.byWidgetPredicate(
    (widget) =>
        widget is PopupMenuButton &&
        (widget.tooltip?.startsWith('Actions for') ?? false),
  );
  await tester.ensureVisible(menu);
  await tester.pumpAndSettle();
  await tester.tap(menu);
  await tester.pumpAndSettle();
  await tester.tap(find.text(action));
  await settle(tester);
}

void main() {
  late AppDatabase db;
  late LocalProfileRepository profiles;
  late LocalScheduleRepository schedules;
  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    profiles = LocalProfileRepository(db);
    schedules = LocalScheduleRepository(db, UuidV7IdGenerator());
    await profiles.create(personal);
  });
  tearDown(() => db.close());

  Future<void> open(WidgetTester tester, {bool dashboard = false}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: dashboard
            ? const ExpenseTrackerApp()
            : MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                theme: AppTheme.light,
                home: const SchedulesPage(profile: personal),
              ),
      ),
    );
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }

  testWidgets('The page and the form say entries also post at midnight', (
    tester,
  ) async {
    final midnight = find.textContaining('at midnight while it is open');
    await open(tester);
    expect(midnight, findsOneWidget);
    await tester.tap(find.text('Add schedule'));
    await tester.pumpAndSettle();
    expect(midnight, findsNWidgets(2));
    await close(tester);
  });

  group('Open past midnight', () {
    DateTime tomorrow() {
      final now = clock.now();
      return DateTime(now.year, now.month, now.day + 1);
    }

    Future<void> saveDueTomorrow(
      WidgetTester tester, {
      required bool automatic,
    }) => tester.runAsync(
      () => schedules.save(
        TransactionSchedule(
          id: 'tomorrow',
          profileId: 'a',
          name: 'Rent',
          amountMinor: 100,
          type: TransactionType.expense,
          categoryId: 'housing',
          startDate: tomorrow(),
          automatic: automatic,
          repeatUnit: RepeatUnit.once,
        ),
      ),
    );

    /// Keeps the app open into tomorrow, with no lifecycle change.
    Future<void> passMidnight(WidgetTester tester) async {
      await tester.pump(tomorrow().difference(clock.now()));
      await settle(tester);
    }

    Future<int> posted(WidgetTester tester) async =>
        (await tester.runAsync(() => db.select(db.transactions).get()))!.length;

    for (final covered in [false, true]) {
      testWidgets(
        'posts an automatic entry ${covered ? 'behind the Schedules page' : 'once'}',
        (tester) async {
          await saveDueTomorrow(tester, automatic: true);
          await open(tester, dashboard: true);
          if (covered) {
            await tester.tap(find.byKey(const Key('dashboard-tab-3')));
            await tester.pumpAndSettle();
            await tester.ensureVisible(find.text('Scheduled transactions'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Scheduled transactions'));
            await settle(tester);
            expect(find.text('Add schedule'), findsOneWidget);
          }
          expect(await posted(tester), 0);
          await passMidnight(tester);
          expect(await posted(tester), 1);
          await close(tester);
        },
      );
    }

    testWidgets('shows a planned entry on Home', (tester) async {
      await saveDueTomorrow(tester, automatic: false);
      await open(tester, dashboard: true);
      expect(find.byKey(const Key('due-entries')), findsNothing);
      await passMidnight(tester);
      expect(find.byKey(const Key('due-entries')), findsOneWidget);
      await close(tester);
    });

    testWidgets('moves a planned entry to Due on the Schedules page', (
      tester,
    ) async {
      await saveDueTomorrow(tester, automatic: false);
      await open(tester);
      expect(find.text('Upcoming'), findsOneWidget);
      await passMidnight(tester);
      expect(find.text('Upcoming'), findsNothing);
      expect(find.text('Due'), findsOneWidget);
      await close(tester);
    });
  });

  for (final automatic in [false, true]) {
    testWidgets(
      'Creates ${automatic ? 'automatic' : 'planned'} schedule through the form',
      (tester) async {
        await open(tester);
        await tester.tap(find.text('Add schedule'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextField, 'Schedule name'),
          'Internet bill',
        );
        final amount = find.widgetWithText(TextField, 'Amount (USD)');
        await tester.ensureVisible(amount);
        await tester.enterText(amount, '25.50');
        if (automatic) {
          final toggle = find.byType(SwitchListTile);
          await tester.ensureVisible(toggle);
          await tester.tap(toggle);
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text('Save schedule'));
        await settle(tester);
        expect(find.text('Internet bill'), findsOneWidget);
        expect(find.text('New schedule'), findsNothing);
        if (!automatic) {
          expect(
            await tester.runAsync(() => db.select(db.transactions).get()),
            isEmpty,
          );
          await tester.tap(find.text('Confirm'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Post entry'));
          await settle(tester);
        }
        final transactions = await tester.runAsync(
          () => db.select(db.transactions).get(),
        );
        expect(transactions, hasLength(1));
        expect(transactions!.single.amountMinor, 2550);
        expect(transactions.single.notes, 'Internet bill');
        await choose(tester, 'Pause');
        expect(find.text('Paused'), findsOneWidget);
        await choose(tester, 'Resume');
        expect(find.text('Paused'), findsNothing);
        expect(
          await tester.runAsync(() => db.select(db.transactions).get()),
          hasLength(1),
        );
        await choose(tester, 'Cancel schedule');
        final confirm = find.widgetWithText(FilledButton, 'Cancel schedule');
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
        expect(find.text('No schedules yet.'), findsOneWidget);
        expect(
          await tester.runAsync(() => db.select(db.transactions).get()),
          hasLength(1),
        );
        await close(tester);
      },
    );
  }

  testWidgets(
    'App launch processes all profiles and resume posts new due entries once',
    (tester) async {
      await tester.runAsync(() async {
        await profiles.create(
          const LocalProfile(
            id: 'b',
            name: 'Household',
            currencyCode: 'USD',
            currencyScale: 2,
          ),
        );
        for (final id in ['a', 'b']) {
          await schedules.save(
            TransactionSchedule(
              id: 'auto',
              profileId: id,
              name: 'Salary',
              amountMinor: 10000,
              type: TransactionType.income,
              categoryId: 'salary',
              startDate: DateTime.now(),
              automatic: true,
              repeatUnit: RepeatUnit.once,
            ),
          );
        }
      });
      await open(tester, dashboard: true);
      expect(
        await tester.runAsync(() => db.select(db.transactions).get()),
        hasLength(2),
      );
      await tester.runAsync(
        () => schedules.save(
          TransactionSchedule(
            id: 'new',
            profileId: 'a',
            name: 'Bill',
            amountMinor: 2000,
            type: TransactionType.expense,
            categoryId: 'housing',
            startDate: DateTime.now(),
            automatic: true,
            repeatUnit: RepeatUnit.once,
          ),
        ),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(
        await tester.runAsync(() => db.select(db.transactions).get()),
        hasLength(3),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(
        await tester.runAsync(() => db.select(db.transactions).get()),
        hasLength(3),
      );
      await tester.tap(find.byKey(const Key('dashboard-tab-3')));
      await tester.pumpAndSettle();
      expect(find.text('Scheduled transactions'), findsOneWidget);
      await tester.ensureVisible(find.text('Scheduled transactions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Scheduled transactions'));
      await settle(tester);
      expect(find.text('Add schedule'), findsOneWidget);
      expect(find.text('Salary'), findsOneWidget);
      await close(tester);
    },
  );

  for (final failedProfileId in ['a', 'b']) {
    testWidgets(
      'Review schedules opens affected profile $failedProfileId and clears resolved errors on return',
      (tester) async {
        await tester.runAsync(() async {
          if (failedProfileId == 'b') {
            await profiles.create(
              const LocalProfile(
                id: 'b',
                name: 'Household',
                currencyCode: 'USD',
                currencyScale: 2,
              ),
            );
          }
          await schedules.save(
            TransactionSchedule(
              id: 'blocked',
              profileId: failedProfileId,
              name: 'Rent',
              amountMinor: 100,
              type: TransactionType.expense,
              categoryId: 'housing',
              startDate: DateTime.now(),
              automatic: true,
              repeatUnit: RepeatUnit.once,
            ),
          );
          await LocalCategoryRepository(db).setArchived(
            profileId: failedProfileId,
            categoryId: 'housing',
            archived: true,
          );
        });
        await open(tester, dashboard: true);
        expect(find.textContaining('need attention.'), findsOneWidget);
        expect(
          find.textContaining(
            'Rent: The selected category is no longer active.',
          ),
          findsOneWidget,
        );
        expect(
          await tester.runAsync(() => db.select(db.transactions).get()),
          isEmpty,
        );
        expect(find.textContaining('Bad state:'), findsNothing);
        expect(find.text('Retry schedules'), findsNothing);
        await tester.tap(find.text('Review schedules'));
        await settle(tester);
        expect(find.text('Rent'), findsOneWidget);
        expect(
          find.text(
            'Category archived. Restore it or edit this schedule before posting.',
          ),
          findsOneWidget,
        );
        // Leaving without a fix must not dismiss the unresolved warning.
        await tester.pageBack();
        await settle(tester);
        expect(find.textContaining('need attention.'), findsOneWidget);
        await tester.tap(find.text('Review schedules'));
        await settle(tester);
        await tester.runAsync(
          () => LocalCategoryRepository(db).setArchived(
            profileId: failedProfileId,
            categoryId: 'housing',
            archived: false,
          ),
        );
        await tester.pageBack();
        await settle(tester);
        expect(find.textContaining('need attention.'), findsNothing);
        expect(
          await tester.runAsync(() => db.select(db.transactions).get()),
          hasLength(1),
        );
        await close(tester);
      },
    );
  }

  final today = DateTime.now();
  DateTime daysAgo(int days) =>
      DateTime(today.year, today.month, today.day - days);
  Future<void> add(
    WidgetTester tester,
    String name, {
    String profileId = 'a',
    int days = 0,
    bool automatic = false,
    bool paused = false,
    RepeatUnit unit = RepeatUnit.once,
  }) => tester.runAsync(() async {
    await schedules.save(
      TransactionSchedule(
        id: name,
        profileId: profileId,
        name: name,
        amountMinor: 10000,
        type: TransactionType.expense,
        categoryId: 'housing',
        startDate: daysAgo(days),
        automatic: automatic,
        repeatUnit: unit,
      ),
    );
    if (paused) {
      await schedules.setPaused(
        profileId: profileId,
        scheduleId: name,
        paused: true,
      );
    }
  });
  final card = find.byKey(const Key('due-entries'));
  Finder inCard(String text) =>
      find.descendant(of: card, matching: find.text(text));

  testWidgets('Home card confirms an adjusted amount, skips and disappears', (
    tester,
  ) async {
    await add(tester, 'Rent', days: 3);
    await add(tester, 'Water', days: 1);
    await open(tester, dashboard: true);
    expect(inCard('Due entries (2)'), findsOneWidget);
    // The title is above the entry cards, not inside one.
    expect(
      find.ancestor(of: inCard('Due entries (2)'), matching: find.byType(Card)),
      findsNothing,
    );
    expect(inCard('-\$100.00'), findsNWidgets(2));
    expect(
      find.descendant(of: card, matching: find.byType(FilledButton)),
      findsNothing,
    );
    expect(
      find.descendant(of: find.byType(Card), matching: find.byType(Card)),
      findsNothing,
    );
    final row = find.ancestor(
      of: inCard('Rent'),
      matching: find.byType(ListTile),
    );
    expect(tester.getSemantics(row).hint, 'Confirm Rent entry');
    await tester.ensureVisible(inCard('Rent'));
    await tester.pumpAndSettle();
    await tester.tap(inCard('Rent'));
    await tester.pumpAndSettle();
    final amount = find.widgetWithText(TextField, 'Amount (USD)');
    expect(tester.widget<TextField>(amount).controller!.text, '100.00');
    await tester.enterText(amount, '0');
    await tester.tap(find.text('Post entry'));
    await settle(tester);
    expect(find.textContaining('Could not post entry'), findsOneWidget);
    await tester.enterText(amount, '123.45');
    await tester.tap(find.text('Post entry'));
    await settle(tester);
    expect(inCard('Due entries (1)'), findsOneWidget);
    expect(inCard('Rent'), findsNothing);
    await tester.ensureVisible(inCard('Water'));
    await tester.tap(inCard('Water'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip entry'));
    await settle(tester);
    expect(find.text('Confirm entry'), findsNothing);
    expect(card, findsNothing);
    final posted = await tester.runAsync(
      () => db.select(db.transactions).get(),
    );
    expect(posted!.single.amountMinor, 12345);
    await close(tester);
  });

  testWidgets('Home card lists three oldest entries of the selected profile', (
    tester,
  ) async {
    await tester.runAsync(
      () => profiles.create(
        const LocalProfile(
          id: 'b',
          name: 'Household',
          currencyCode: 'USD',
          currencyScale: 2,
        ),
      ),
    );
    await add(tester, 'Other profile', profileId: 'b', days: 9);
    await add(tester, 'Paused', days: 9, paused: true);
    await add(tester, 'Auto', days: 9, automatic: true);
    await add(tester, 'Future', days: -1);
    for (var i = 1; i <= 4; i++) {
      await add(tester, 'Bill $i', days: i);
    }
    await open(tester, dashboard: true);
    expect(inCard('Due entries (4)'), findsOneWidget);
    for (final name in ['Bill 4', 'Bill 3', 'Bill 2']) {
      expect(inCard(name), findsOneWidget);
    }
    for (final name in [
      'Bill 1',
      'Other profile',
      'Paused',
      'Auto',
      'Future',
    ]) {
      expect(inCard(name), findsNothing);
    }
    await tester.ensureVisible(inCard('View all'));
    await tester.tap(inCard('View all'));
    await settle(tester);
    expect(find.text('Add schedule'), findsOneWidget);
    await close(tester);
  });

  testWidgets('A failed skip keeps the form open with the reason', (
    tester,
  ) async {
    await add(tester, 'Rent', days: 1);
    await open(tester, dashboard: true);
    await tester.ensureVisible(inCard('Rent'));
    await tester.tap(inCard('Rent'));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => schedules.delete(profileId: 'a', scheduleId: 'Rent'),
    );
    await tester.tap(find.text('Skip entry'));
    await settle(tester);
    expect(find.textContaining('Could not skip entry'), findsOneWidget);
    expect(find.text('Confirm entry'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Schedule card lines up with the page and skips from its menu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await add(tester, 'Rent');
    await open(tester);
    final card = tester.getRect(
      find.ancestor(of: find.text('Rent'), matching: find.byType(Card)),
    );
    final button = tester.getRect(
      find.widgetWithText(FilledButton, 'Add schedule'),
    );
    expect((card.left, card.right), (16, 374));
    expect((button.left, button.right), (16, 374));
    expect(find.text('-\$100.00'), findsOneWidget);
    // The menu dots sit as far from the card edge as the category tile.
    expect(
      card.right - tester.getRect(find.byIcon(Icons.adaptive.more)).right,
      tester.getRect(find.byType(CategoryAvatar)).left - card.left,
    );
    await choose(tester, 'Edit');
    expect(find.text('Edit schedule'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await choose(tester, 'Skip entry');
    final row = await tester.runAsync(
      () => db.select(db.transactionSchedules).getSingle(),
    );
    expect(row!.nextIndex, 1);
    expect(
      await tester.runAsync(() => db.select(db.transactions).get()),
      isEmpty,
    );
    await close(tester);
  });

  testWidgets('Schedules are grouped by status, due ones first', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(411, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await add(tester, 'Gym', days: 1, paused: true, unit: RepeatUnit.week);
    await add(tester, 'Trip', days: -3);
    await add(tester, 'Rent', days: 1);
    Finder heading(String status) =>
        find.byKey(ValueKey('schedule-group-$status'));
    await open(tester);
    expect(heading('completed'), findsNothing);
    await close(tester);
    // Posting moves the monthly entry ahead and completes the one-time one.
    await add(tester, 'Music', automatic: true, unit: RepeatUnit.month);
    await add(tester, 'Course', days: 1, automatic: true);
    await tester.runAsync(
      () => schedules.postDueAutomatic('a', DateTime.now()),
    );
    await open(tester);
    final tops = [
      for (final finder in [
        heading('due'),
        find.text('Rent'),
        heading('upcoming'),
        find.text('Trip'),
        find.text('Music'),
        heading('paused'),
        find.text('Gym'),
        heading('completed'),
        find.text('Course'),
      ])
        tester.getTopLeft(finder).dy,
    ];
    expect(tops, [...tops]..sort());
    // Only the due planned entry can be confirmed.
    expect(find.widgetWithText(FilledButton, 'Confirm'), findsOneWidget);
    expect(find.text('Every week'), findsOneWidget);
    expect(find.text('Every month · Automatic'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Only due and upcoming cards are tinted, with readable text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(411, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await add(tester, 'Course', days: 1, automatic: true);
    await tester.runAsync(
      () => schedules.postDueAutomatic('a', DateTime.now()),
    );
    await add(tester, 'Rent', days: 1);
    await add(tester, 'Trip', days: -3);
    await add(tester, 'Gym', days: 1, paused: true);
    await tester.runAsync(
      () => LocalCategoryRepository(db)
          .setArchived(profileId: 'a', categoryId: 'housing', archived: true),
    );
    await open(tester);

    final theme = Theme.of(tester.element(find.text('Rent')));
    final semantic = theme.extension<AppSemanticColors>()!;
    // The color that text or an icon is painted in.
    Color? color(Finder finder) => tester
        .widget<RichText>(
          find.descendant(of: finder, matching: find.byType(RichText)),
        )
        .text
        .style
        ?.color;
    for (final (name, tinted) in [
      ('Rent', true),
      ('Trip', true),
      ('Gym', false),
      ('Course', false),
    ]) {
      final row = find.ancestor(
        of: find.text(name),
        matching: find.byType(Card),
      );
      Finder inRow(Finder finder) => find.descendant(of: row, matching: finder);
      final avatar = inRow(find.byType(CategoryAvatar));
      expect(
        tester.widget<Card>(row).color,
        tinted
            ? CategoryAvatar.rowTint(
                theme.colorScheme,
                tester.widget<CategoryAvatar>(avatar).colorArgb,
              )
            : null,
        reason: name,
      );
      final body = theme.textTheme.bodyLarge!.color;
      expect(
        color(inRow(find.textContaining('One-time'))),
        tinted ? body : theme.colorScheme.onSurfaceVariant,
        reason: name,
      );
      if (tinted) {
        expect(color(inRow(find.byIcon(Icons.adaptive.more))), body);
      }
      expect(
        color(inRow(find.text('-\$100.00'))),
        semantic.onExpenseContainer,
        reason: name,
      );
      expect(
        color(inRow(find.textContaining('Category archived.'))),
        semantic.onExpenseContainer,
        reason: name,
      );
      expect(
        tester.getCenter(avatar).dy,
        moreOrLessEquals(tester.getCenter(row).dy, epsilon: 0.5),
        reason: name,
      );
    }
    expect(
      color(find.textContaining('Due ')),
      theme.textTheme.bodyLarge!.color,
    );
    await close(tester);
  });

  testWidgets('A due schedule card fits a 320px screen with 2x text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await add(tester, 'A very long schedule name for the apartment rent');
    await open(tester);
    await tester.scrollUntilVisible(
      find.text('Confirm'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('Home card fits a 320px screen with 2x text', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await add(tester, 'A very long schedule name for the apartment rent');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          theme: AppTheme.light,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: DueEntriesCard(profile: personal),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
    expect(card, findsOneWidget);
    expect(
      tester.getTopLeft(find.text('-\$100.00')).dy,
      greaterThanOrEqualTo(
        tester.getBottomLeft(find.textContaining('A very long')).dy,
      ),
    );
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('Home rows are laid out as transaction rows', (tester) async {
    tester.view.physicalSize = const Size(411, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await add(tester, 'Rent');
    await open(tester, dashboard: true);

    final name = tester.getRect(inCard('Rent'));
    final amount = tester.getRect(inCard('-\$100.00'));
    final date = tester.getRect(
      inCard('Due ${DateFormat.MMMd().format(daysAgo(0))}'),
    );
    expect(amount.left, greaterThan(name.right));
    expect(date.top, greaterThanOrEqualTo(amount.bottom));
    expect(date.right, amount.right);
    expect(inCard('Confirm'), findsNothing);

    final row = find.ancestor(of: inCard('Rent'), matching: find.byType(Card));
    final avatar = tester.widget<CategoryAvatar>(
      find.descendant(of: row, matching: find.byType(CategoryAvatar)),
    );
    final theme = Theme.of(tester.element(row));
    expect(
      tester.widget<Card>(row).color,
      CategoryAvatar.rowTint(theme.colorScheme, avatar.colorArgb),
    );
    expect(
      tester.widget<Text>(inCard('-\$100.00')).style?.color,
      theme.extension<AppSemanticColors>()!.onExpenseContainer,
    );
    await close(tester);
  });

  for (final (automatic, choice, posted, nextIndex) in [
    (true, 'Post missed', 3, 3),
    (true, 'Skip missed', 1, 3),
    (false, 'Keep to confirm', 0, 0),
    (false, 'Skip missed', 0, 2),
    (true, 'Stay paused', 0, 0),
  ]) {
    testWidgets(
      'Resuming ${automatic ? 'automatic' : 'planned'} schedule: $choice',
      (tester) async {
        await add(
          tester,
          'Rent',
          days: 2,
          automatic: automatic,
          paused: true,
          unit: RepeatUnit.day,
        );
        await open(tester);
        await choose(tester, 'Resume');
        expect(
          find.textContaining('missed 2 entries before today'),
          findsOneWidget,
        );
        await tester.tap(find.text(choice));
        await settle(tester);
        expect(
          await tester.runAsync(() => db.select(db.transactions).get()),
          hasLength(posted),
        );
        final row = await tester.runAsync(
          () => db.select(db.transactionSchedules).getSingle(),
        );
        expect(row!.nextIndex, nextIndex);
        expect(row.paused, choice == 'Stay paused' ? 1 : 0);
        await close(tester);
      },
    );
  }

  testWidgets('A backdated automatic schedule asks before posting', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Add schedule'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Schedule name'),
      'Coffee',
    );
    final amount = find.widgetWithText(TextField, 'Amount (USD)');
    await tester.ensureVisible(amount);
    await tester.enterText(amount, '25.50');
    final toggle = find.byType(SwitchListTile);
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    final repeat = find.text('Monthly');
    await tester.ensureVisible(repeat);
    await tester.tap(repeat);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daily').last);
    await tester.pumpAndSettle();
    final firstDate = find.byType(DateField).first;
    await tester.ensureVisible(firstDate);
    await tester.tap(firstDate);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    final start = daysAgo(2);
    await tester.enterText(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.byType(TextField),
      ),
      '${start.month}/${start.day}/${start.year}',
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save schedule'));
    await settle(tester);
    expect(
      find.textContaining(
        'Saving posts 3 entries of \$25.50 now, starting from '
        '${DateFormat.yMMMd().format(start)}.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('a later first date'), findsOneWidget);
    await tester.tap(find.text('Go back'));
    await settle(tester);
    expect(find.text('New schedule'), findsOneWidget);
    expect(find.text('Coffee'), findsOneWidget);
    expect(
      await tester.runAsync(() => db.select(db.transactionSchedules).get()),
      isEmpty,
    );
    expect(
      await tester.runAsync(() => db.select(db.transactions).get()),
      isEmpty,
    );

    await tester.tap(find.text('Save schedule'));
    await settle(tester);
    await tester.tap(find.text('Save and post'));
    await settle(tester);
    expect(find.text('New schedule'), findsNothing);
    expect(
      await tester.runAsync(() => db.select(db.transactions).get()),
      hasLength(3),
    );
    await close(tester);
  });

  testWidgets('Switching to automatic counts only unposted entries', (
    tester,
  ) async {
    await add(tester, 'Rent', days: 2, unit: RepeatUnit.day);
    await tester.runAsync(
      () => schedules.postOrSkip(
        profileId: 'a',
        scheduleId: 'Rent',
        expectedIndex: 0,
        now: DateTime.now(),
        skip: true,
      ),
    );
    await open(tester);
    await choose(tester, 'Edit');
    final toggle = find.byType(SwitchListTile);
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save schedule'));
    await settle(tester);
    expect(
      find.textContaining('Saving posts 2 entries of \$100.00 now'),
      findsOneWidget,
    );
    expect(find.textContaining('turn off automatic posting'), findsOneWidget);
    await tester.tap(find.text('Save and post'));
    await settle(tester);
    expect(
      await tester.runAsync(() => db.select(db.transactions).get()),
      hasLength(2),
    );
    await close(tester);
  });

  testWidgets('Editing a paused automatic schedule does not ask', (
    tester,
  ) async {
    await add(
      tester,
      'Rent',
      days: 2,
      automatic: true,
      paused: true,
      unit: RepeatUnit.day,
    );
    await open(tester);
    await choose(tester, 'Edit');
    await tester.tap(find.text('Save schedule'));
    await settle(tester);
    expect(find.text('Post past entries?'), findsNothing);
    expect(find.text('Edit schedule'), findsNothing);
    expect(
      await tester.runAsync(() => db.select(db.transactions).get()),
      isEmpty,
    );
    await close(tester);
  });

  testWidgets('A schedule name stops at 30 characters', (tester) async {
    await open(tester);
    await tester.tap(find.text('Add schedule'));
    await tester.pumpAndSettle();
    final name = find.widgetWithText(TextField, 'Schedule name');
    await tester.enterText(name, 'a' * 40);
    expect(tester.widget<TextField>(name).controller!.text, 'a' * 30);
    await close(tester);
  });

  testWidgets('A double tap on Save adds one schedule', (tester) async {
    await open(tester);
    await tester.tap(find.text('Add schedule'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Schedule name'),
      'Coffee',
    );
    final amount = find.widgetWithText(TextField, 'Amount (USD)');
    await tester.ensureVisible(amount);
    await tester.enterText(amount, '25.50');
    await tester.tap(find.text('Save schedule'));
    await tester.tap(find.text('Save schedule'));
    await settle(tester);
    expect(
      await tester.runAsync(() => db.select(db.transactionSchedules).get()),
      hasLength(1),
    );
    expect(find.byType(SchedulesPage), findsOneWidget);
    await close(tester);
  });

  testWidgets('An invalid interval is reported on its field', (tester) async {
    await open(tester);
    await tester.tap(find.text('Add schedule'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Schedule name'),
      'Coffee',
    );
    final amount = find.widgetWithText(TextField, 'Amount (USD)');
    await tester.ensureVisible(amount);
    await tester.enterText(amount, '25.50');
    final interval = find.widgetWithText(TextField, 'Every N months');
    Future<void> submit(String value) async {
      await tester.ensureVisible(interval);
      await tester.enterText(interval, value);
      await tester.tap(find.text('Save schedule'));
      await settle(tester);
    }

    for (final value in ['', '0', '1000', '1.5']) {
      await submit(value);
      expect(
        find.text('Enter a whole number from 1 to 999.'),
        findsOneWidget,
        reason: 'interval "$value"',
      );
    }
    expect(find.textContaining('Could not save'), findsNothing);
    expect(
      await tester.runAsync(() => db.select(db.transactionSchedules).get()),
      isEmpty,
    );

    await tester.ensureVisible(interval);
    await tester.enterText(interval, '٢');
    expect(tester.widget<TextField>(interval).controller!.text, '2');
    await tester.tap(find.text('Save schedule'));
    await settle(tester);
    expect(find.text('New schedule'), findsNothing);
    final saved = await tester.runAsync(
      () => db.select(db.transactionSchedules).get(),
    );
    expect(saved!.single.repeatInterval, 2);
    await close(tester);
  });

  group('All due entries', () {
    final all = find.text('Confirm or skip all');
    final form = find.byType(DueEntriesDialog);
    Finder inForm(String text) =>
        find.descendant(of: form, matching: find.text(text));
    CheckboxListTile row(WidgetTester tester, String id) =>
        tester.widget<CheckboxListTile>(find.byKey(Key('due-$id')));
    bool enabled(WidgetTester tester, Type type, String label) => tester
        .widget<ButtonStyleButton>(find.widgetWithText(type, label))
        .enabled;
    Future<int> posted(WidgetTester tester) async =>
        (await tester.runAsync(() => db.select(db.transactions).get()))!.length;
    Future<void> openForm(WidgetTester tester) async {
      await tester.ensureVisible(all);
      await tester.pumpAndSettle();
      await tester.tap(all);
      await tester.pumpAndSettle();
    }

    testWidgets('are offered from the second entry on', (tester) async {
      await add(tester, 'Rent', days: 1);
      await open(tester);
      expect(all, findsNothing);
      await close(tester);
      await open(tester, dashboard: true);
      expect(all, findsNothing);
      await close(tester);
    });

    testWidgets('count every missed date of one schedule', (tester) async {
      await add(tester, 'Gym', days: 7, unit: RepeatUnit.week);
      await open(tester);
      expect(all, findsOneWidget);
      await openForm(tester);
      expect(
        inForm('2 entries since ${DateFormat.yMMMd().format(daysAgo(7))}'),
        findsOneWidget,
      );
      expect(inForm('-\$200.00'), findsOneWidget);
      expect(find.text('Post 2'), findsOneWidget);
      await close(tester);
    });

    testWidgets('post the ticked rows from Home, beyond the three shown', (
      tester,
    ) async {
      for (var i = 1; i <= 4; i++) {
        await add(tester, 'Bill $i', days: i);
      }
      await open(tester, dashboard: true);
      await openForm(tester);
      expect(find.text('Post 4'), findsOneWidget);
      await tester.ensureVisible(inForm('Bill 1'));
      await tester.tap(inForm('Bill 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Post 3'));
      await settle(tester);
      expect(form, findsNothing);
      expect(await posted(tester), 3);
      expect(inCard('Due entries (1)'), findsOneWidget);
      expect(inCard('Bill 1'), findsOneWidget);
      await close(tester);
    });

    testWidgets('skip from the Schedules page', (tester) async {
      await add(tester, 'Rent', days: 1);
      await add(tester, 'Water', days: 2);
      await open(tester);
      await openForm(tester);
      await tester.tap(find.text('Skip 2'));
      await settle(tester);
      expect(form, findsNothing);
      expect(find.text('Due'), findsNothing);
      expect(await posted(tester), 0);
      expect(
        await tester.runAsync(() => db.select(db.scheduleOccurrences).get()),
        hasLength(2),
      );
      await close(tester);
    });

    testWidgets('leave an archived category unticked and only skippable', (
      tester,
    ) async {
      await add(tester, 'Rent', days: 1);
      await add(tester, 'Water', days: 2);
      await tester.runAsync(
        () => LocalCategoryRepository(db)
            .setArchived(profileId: 'a', categoryId: 'housing', archived: true),
      );
      await open(tester);
      await openForm(tester);
      expect(row(tester, 'Rent').value, isFalse);
      expect(row(tester, 'Water').value, isFalse);
      expect(
        inForm('Category archived. It can only be skipped.'),
        findsNWidgets(2),
      );
      expect(enabled(tester, TextButton, 'Skip 0'), isFalse);
      expect(enabled(tester, FilledButton, 'Post 0'), isFalse);
      await tester.tap(inForm('Rent'));
      await tester.pumpAndSettle();
      expect(enabled(tester, TextButton, 'Skip 1'), isTrue);
      expect(enabled(tester, FilledButton, 'Post 1'), isFalse);
      await close(tester);
    });

    testWidgets('keep the form open with the reason when one fails', (
      tester,
    ) async {
      await add(tester, 'Rent', days: 2);
      await add(tester, 'Water', days: 1);
      await open(tester);
      await openForm(tester);
      await tester.runAsync(
        () => schedules.postOrSkip(
          profileId: 'a',
          scheduleId: 'Water',
          expectedIndex: 0,
          now: DateTime.now(),
          skip: true,
        ),
      );
      await tester.tap(find.text('Post 2'));
      await settle(tester);
      expect(
        inForm(
          'Could not post entries: Water: This occurrence was already '
          'processed. Refresh and try again.',
        ),
        findsOneWidget,
      );
      expect(await posted(tester), 0);
      await close(tester);
    });

    testWidgets('fit a 320px screen with 2x text', (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const name = 'A very long schedule name for the apartment rent';
      await add(tester, name, days: 7, unit: RepeatUnit.week);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            theme: AppTheme.light,
            home: const Scaffold(
              body: SingleChildScrollView(
                child: DueEntriesCard(profile: personal),
              ),
            ),
          ),
        ),
      );
      await settle(tester);
      await openForm(tester);
      expect(inForm(name), findsOneWidget);
      expect(tester.takeException(), isNull);
      await close(tester);
      await open(tester);
      // The heading is built only once it is scrolled near.
      await tester.scrollUntilVisible(
        all,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await openForm(tester);
      expect(form, findsOneWidget);
      expect(tester.takeException(), isNull);
      await close(tester);
    });
  });
}
