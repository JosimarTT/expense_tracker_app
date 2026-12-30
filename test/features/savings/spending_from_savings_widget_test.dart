import 'package:drift/native.dart';
import 'package:expense_tracker_app/app/expense_tracker_app.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/core/database/app_database.dart';
import 'package:expense_tracker_app/core/widgets/app_dropdown.dart';
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/transactions/data/local_transaction_repository.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/finders.dart';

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
    final repository = LocalTransactionRepository(db);
    for (final (id, amount, type, category) in [
      ('salary', 500000, TransactionType.income, 'salary'),
      ('rent', 200000, TransactionType.expense, 'groceries'),
      ('saved', 300000, TransactionType.savings, 'investments'),
    ]) {
      await repository.save(
        FinancialTransaction(
          id: id,
          profileId: 'a',
          amountMinor: amount,
          type: type,
          categoryId: category,
          occurredAt: DateTime.now(),
        ),
      );
    }
  });
  tearDown(() => db.close());

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const ExpenseTrackerApp(),
      ),
    );
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }

  Future<void> chooseType(WidgetTester tester, String from, String to) async {
    final dropdown = find.byType(AppDropdown<TransactionType>);
    await tester.ensureVisible(dropdown);
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text(to).last);
    await tester.pumpAndSettle();
  }

  final paidSwitch = find.byKey(const Key('paid-from-savings'));

  testWidgets('An expense paid from savings is recorded and shown', (
    tester,
  ) async {
    await open(tester);
    expect(find.text(r'$3,000.00 left'), findsOneWidget);
    expect(find.textContaining('From\u00A0savings'), findsNothing);

    await tester.tap(find.byKey(const Key('add-transaction')));
    await settle(tester);
    expect(find.text(r'Savings left: $3,000.00'), findsOneWidget);
    await tester.ensureVisible(paidSwitch);
    await tester.tap(paidSwitch);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(paidSwitch).value, isTrue);

    // Another type hides the switch and drops the mark.
    await chooseType(tester, 'Expense', 'Income');
    expect(paidSwitch, findsNothing);
    await chooseType(tester, 'Income', 'Expense');
    expect(tester.widget<SwitchListTile>(paidSwitch).value, isFalse);
    await tester.ensureVisible(paidSwitch);
    await tester.tap(paidSwitch);
    await tester.enterText(
      find.widgetWithText(TextField, 'Amount (USD)'),
      '2000',
    );
    await tester.tap(find.text('Save'));
    await settle(tester);

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('summary-expenses')),
        matching: find.text(r'-$4,000.00'),
      ),
      findsOneWidget,
    );
    expect(find.text('40% of income'), findsOneWidget);
    expect(
      find.text(
        'From\u00A0income\u00A0\$2,000.00\u00A0· From\u00A0savings\u00A0\$2,000.00',
      ),
      findsOneWidget,
    );
    expect(find.text(r'$1,000.00 left'), findsOneWidget);

    await tester.tap(find.byKey(const Key('dashboard-tab-1')));
    await settle(tester);
    expect(find.text('Paid from savings'), findsOneWidget);

    await tester.tap(find.byKey(const Key('dashboard-tab-2')));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('monthly-summary')),
      200,
    );
    expect(findSummaryRow('Expenses', r'$4,000.00'), findsOneWidget);
    expect(findSummaryRow('Paid from savings', r'$2,000.00'), findsOneWidget);
    // Income 5,000 - expenses from income 2,000 - savings 3,000.
    expect(
      tester.widget<Text>(find.byKey(const Key('remaining-amount'))).data,
      r'$0.00',
    );
    await close(tester);
  });

  testWidgets('The new lines fit a narrow screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.runAsync(
      () => LocalTransactionRepository(db).save(
        FinancialTransaction(
          id: 'laptop',
          profileId: 'a',
          amountMinor: 123456789012,
          type: TransactionType.expense,
          categoryId: 'groceries',
          occurredAt: DateTime.now(),
          paidFromSavings: true,
        ),
      ),
    );
    await open(tester);
    expect(find.textContaining('From\u00A0savings'), findsOneWidget);
    expect(find.textContaining(' left'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('add-transaction')));
    await settle(tester);
    await tester.ensureVisible(paidSwitch);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await close(tester);
  });
}
