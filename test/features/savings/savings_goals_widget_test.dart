import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:expense_tracker_app/app/expense_tracker_app.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/core/database/app_database.dart';
import 'package:expense_tracker_app/features/profiles/data/local_category_repository.dart';
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/category.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_manager_page.dart';
import 'package:expense_tracker_app/features/transactions/data/local_transaction_repository.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase db;
  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await LocalProfileRepository(db).create(
      const LocalProfile(
        id: 'a',
        name: 'Personal',
        currencyCode: 'USD',
        currencyScale: 2,
      ),
    );
  });
  tearDown(() => db.close());

  Future<void> open(WidgetTester tester, {bool failing = false}) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          databaseProvider.overrideWithValue(db),
          if (failing)
            savingsByCategoryProvider.overrideWith(
              (ref, key) => Stream.error(StateError('unreadable')),
            ),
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

  Future<void> setGoal({int goal = 130000, DateTime? date}) =>
      LocalCategoryRepository(db).save(
        'a',
        TransactionCategory(
          id: 'emergency_fund',
          name: 'Emergency fund',
          type: TransactionType.savings,
          iconKey: 'health_and_safety',
          colorArgb: 0xFF8CCFCB,
          defaultBudgetBucket: null,
          goalMinor: goal,
          goalDate: date,
        ),
      );

  Future<void> deposit(String id, int amountMinor) =>
      LocalTransactionRepository(db).save(
        FinancialTransaction(
          id: id,
          profileId: 'a',
          notes: '',
          amountMinor: amountMinor,
          type: TransactionType.savings,
          categoryId: 'emergency_fund',
          occurredAt: clock.now(),
        ),
      );

  final card = find.byKey(const Key('savings-goals'));
  Finder inCard(String text) =>
      find.descendant(of: card, matching: find.text(text));

  testWidgets('Home shows goal progress over all dates', (tester) async {
    await open(tester);
    expect(card, findsNothing);

    final now = clock.now();
    final date = DateTime.utc(now.year + 1, now.month, 1);
    final by = DateFormat.yMMMd().format(date);
    await tester.runAsync(() => setGoal(date: date));
    await settle(tester);
    await tester.scrollUntilVisible(card, 200);
    expect(inCard('Emergency fund'), findsOneWidget);
    expect(inCard(r'$1,300.00 to go'), findsOneWidget);
    expect(inCard(r'$0.00 of $1,300.00'), findsOneWidget);
    final monthly = 'Save \$100.00 a month to reach it by $by.';
    expect(inCard(monthly), findsOneWidget);

    await tester.runAsync(() => deposit('one', 5000));
    await settle(tester);
    expect(inCard(r'$50.00 of $1,300.00'), findsOneWidget);
    expect(inCard(monthly), findsOneWidget);

    // Another month changes nothing: goals are over all dates.
    await tester.scrollUntilVisible(find.byTooltip('Previous month'), -200);
    await tester.tap(find.byTooltip('Previous month'));
    await settle(tester);
    await tester.scrollUntilVisible(card, 200);
    expect(inCard(r'$50.00 of $1,300.00'), findsOneWidget);

    await tester.runAsync(() => deposit('two', 130000));
    await settle(tester);
    expect(inCard(r'$50.00 extra'), findsOneWidget);
    expect(inCard(monthly), findsNothing);

    await tester.tap(inCard('Manage'));
    await settle(tester);
    expect(find.byType(CategoryManagerPage), findsOneWidget);
    await close(tester);
  });

  testWidgets('A goal card fits a narrow screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.runAsync(
      () => setGoal(goal: 999999999999, date: DateTime.utc(2150, 1, 1)),
    );
    await open(tester);
    await tester.scrollUntilVisible(card, 200);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('A failed load offers a retry', (tester) async {
    await tester.runAsync(setGoal);
    await open(tester, failing: true);
    await tester.scrollUntilVisible(
      find.text('Could not load savings goals. Retry'),
      200,
    );
    expect(card, findsNothing);
    await close(tester);
  });
}
