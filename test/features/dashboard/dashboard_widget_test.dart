import 'package:expense_tracker_app/core/errors/error_message.dart';
import 'package:expense_tracker_app/core/errors/user_error.dart';
import 'package:clock/clock.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/features/profiles/domain/category.dart';
import 'package:expense_tracker_app/features/profiles/data/local_category_repository.dart';
import 'package:drift/native.dart';
import 'package:expense_tracker_app/app/expense_tracker_app.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/widgets/mascot_image.dart';
import 'package:expense_tracker_app/app/theme/app_colors.dart';
import 'package:expense_tracker_app/core/database/app_database.dart'
    hide BudgetBucket;
import 'package:expense_tracker_app/features/budgets/data/local_budget_repository.dart';
import 'package:expense_tracker_app/features/budgets/domain/budget_rule.dart';
import 'package:expense_tracker_app/features/dashboard/presentation/dashboard_page.dart';
import 'package:expense_tracker_app/features/dashboard/presentation/dashboard_bottom_bar.dart';
import 'package:expense_tracker_app/features/dashboard/presentation/dashboard_empty_state.dart';
import 'package:expense_tracker_app/features/dashboard/presentation/dashboard_summary_card.dart';
import 'package:expense_tracker_app/features/dashboard/presentation/monthly_budget_card.dart';
import 'package:expense_tracker_app/features/dashboard/presentation/spending_charts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_avatar.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_manager_page.dart';
import 'package:expense_tracker_app/features/profiles/presentation/profile_selector.dart';
import 'package:expense_tracker_app/features/savings/domain/savings_repository.dart';
import 'package:expense_tracker_app/features/transactions/data/local_transaction_repository.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/domain/new_transaction_date.dart';
import 'package:expense_tracker_app/features/transactions/domain/transaction_filter.dart';
import 'package:expense_tracker_app/features/transactions/presentation/transaction_dialog.dart';
import 'package:expense_tracker_app/features/transactions/presentation/transaction_scope_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../../support/finders.dart';
import '../../support/transactions.dart';

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
}

/// The confirm button [label] of an open dialog uses the error color.
void expectDestructive(WidgetTester tester, String label) {
  final button = find.widgetWithText(FilledButton, label);
  final colors = Theme.of(tester.element(button)).colorScheme;
  expect(
    tester.widget<FilledButton>(button).style?.backgroundColor?.resolve({}),
    colors.error,
  );
}

/// The list's query, the only one with a limit, fails while [failing].
class FailingListRepository extends LocalTransactionRepository {
  FailingListRepository(super.database);

  bool failing = true;

  @override
  Stream<TransactionPage> watchPage(
    String profileId,
    TransactionFilter filter, {
    TransactionSort sort = TransactionSort.newestFirst,
    int? limit,
  }) => failing && limit != null
      ? Stream.error(StateError('Broken.'))
      : super.watchPage(profileId, filter, sort: sort, limit: limit);
}

class FailingSavingsRepository implements SavingsRepository {
  @override
  Future<void> setAutoSavings(String profileId, bool enabled, DateTime now) =>
      throw UnimplementedError();

  @override
  Future<void> recalculateUnusedMoney(
    String profileId,
    DateTime now, {
    Set<String>? changedMonths,
  }) async => throw const ProblemError(Problem.totalsOutOfRange);
}

void main() {
  late AppDatabase db;
  final today = DateTime.now();
  // Loaded fonts stay for the whole file, so load once for every test.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final loader = FontLoader('Nunito')
      ..addFont(rootBundle.load('assets/fonts/Nunito-Variable.ttf'));
    await loader.load();
  });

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

  Future<void> save(
    String id,
    TransactionType type,
    int amount, {
    int day = 1,
  }) => LocalTransactionRepository(db).save(
    FinancialTransaction(
      id: id,
      profileId: 'a',
      notes: id,
      amountMinor: amount,
      type: type,
      categoryId: switch (type) {
        TransactionType.income => 'salary',
        TransactionType.expense => 'groceries',
        TransactionType.savings => 'investments',
      },
      occurredAt: DateTime(today.year, today.month, day, 9),
    ),
  );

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

  testWidgets(
    'Empty month has the Stitch summary, illustrated state and working add action',
    (tester) async {
      await open(tester);
      expect(find.byType(AppBar), findsNothing);
      expect(find.byType(DashboardSummaryCard), findsOneWidget);
      expect(find.byKey(const ValueKey('summary-savings')), findsOneWidget);
      expect(find.text('Hi, Personal!'), findsNothing);
      expect(find.text("Let's manage your money"), findsNothing);
      expect(find.byTooltip('Settings and tracker management'), findsNothing);
      expect(find.text('Personal'), findsOneWidget);
      expect(find.byKey(const Key('monthly-summary')), findsNothing);
      expect(find.byKey(const Key('remaining-amount')), findsNothing);
      expect(find.text('Set monthly budget'), findsNothing);
      expect(find.byType(SpendingOverview), findsOneWidget);
      expect(find.byType(PieChart), findsNothing);
      expect(
        find.text(
          'No expenses this month. Your category breakdown will appear here.',
        ),
        findsOneWidget,
      );
      expect(find.byTooltip('Previous month'), findsOneWidget);
      expect(find.byTooltip('Next month'), findsOneWidget);
      expect(find.byKey(const Key('add-transaction')), findsOneWidget);
      await tester.scrollUntilVisible(find.byType(DashboardEmptyState), 200);
      await tester.ensureVisible(find.text('Add first transaction'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add first transaction'));
      await tester.pumpAndSettle();
      expect(find.text('Add transaction'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(
        await tester.runAsync(() => db.select(db.transactions).get()),
        isEmpty,
      );
      await close(tester);
    },
  );

  testWidgets('Summary arrows precede labels on the same row above amounts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await open(tester);
    for (final (label, icon, amount) in [
      ('Expenses', Icons.call_made_rounded, r'-$0.00'),
      ('Income', Icons.call_received_rounded, r'+$0.00'),
      ('Savings', Icons.savings_rounded, r'$0.00'),
    ]) {
      final card = find.byKey(ValueKey('summary-${label.toLowerCase()}'));
      final arrow = find.descendant(of: card, matching: find.byIcon(icon));
      final title = find.descendant(of: card, matching: find.text(label));
      final value = find.descendant(of: card, matching: find.text(amount));
      expect(tester.getRect(arrow).right, lessThan(tester.getRect(title).left));
      expect(
        tester.getCenter(arrow).dy,
        closeTo(tester.getCenter(title).dy, 1),
      );
      expect(
        tester.getRect(value).top,
        greaterThan(tester.getRect(title).bottom),
      );
      expect(tester.widget<Icon>(arrow).semanticLabel, isNull);
      expect(tester.widget<Icon>(arrow).size, 24);
    }
    await close(tester);
  });

  for (final (income, percent, value) in [
    (0, null, null),
    (20000, '25%', 0.25),
    (4000, '125%', 1.0),
  ]) {
    testWidgets('Expenses compares with an income of $income', (tester) async {
      await tester.runAsync(() async {
        if (income > 0) {
          await save('Income', TransactionType.income, income);
        }
        await save('Spend', TransactionType.expense, 5000);
      });
      await open(tester);
      final card = find.byKey(const ValueKey('summary-expenses'));
      final text = find.descendant(
        of: card,
        matching: find.textContaining('of income'),
      );
      final bar = find.descendant(
        of: card,
        matching: find.byType(LinearProgressIndicator),
      );
      if (percent == null) {
        expect(text, findsNothing);
        expect(bar, findsNothing);
      } else {
        expect(tester.widget<Text>(text).data, '$percent of income');
        expect(tester.widget<LinearProgressIndicator>(bar).value, value);
      }
      await close(tester);
    });
  }

  testWidgets('Changing month keeps the content without a spinner', (
    tester,
  ) async {
    await tester.runAsync(() => save('Income', TransactionType.income, 1000));
    await open(tester);
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byKey(const ValueKey('summary-savings')), findsOneWidget);
    await settle(tester);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await close(tester);
  });

  testWidgets('Home savings tile follows month and profile, no separate card', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await save('Income', TransactionType.income, 100000);
      await save('Saved', TransactionType.savings, 5000);
      await LocalProfileRepository(db).create(
        const LocalProfile(
          id: 'b',
          name: 'Other profile',
          currencyCode: 'USD',
          currencyScale: 2,
        ),
      );
      await LocalTransactionRepository(db).save(
        FinancialTransaction(
          id: 'other-savings',
          profileId: 'b',
          categoryId: 'investments',
          amountMinor: 90000,
          type: TransactionType.savings,
          occurredAt: DateTime(today.year, today.month, 1),
        ),
      );
    });
    await open(tester);
    final tile = find.byKey(const ValueKey('summary-savings'));
    expect(
      find.descendant(of: tile, matching: find.text(r'$50.00')),
      findsOneWidget,
    );
    expect(find.text('Savings this month'), findsNothing);
    await tester.runAsync(
      () => save('More saved', TransactionType.savings, 5000),
    );
    await settle(tester);
    expect(
      find.descendant(of: tile, matching: find.text(r'$100.00')),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: tile, matching: find.text(r'$0.00')),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Personal').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other profile (USD)').last);
    await settle(tester);
    expect(
      find.descendant(of: tile, matching: find.text(r'$900.00')),
      findsOneWidget,
    );
    await close(tester);
  });

  for (final (width, scale, income, sideBySide) in [
    (390.0, 1.0, 1250000, true),
    (360.0, 1.0, 1250000, true),
    (360.0, 1.0, 1234567890, false),
    (320.0, 2.0, 1250000, false),
  ]) {
    testWidgets(
      'Summary leads with Expenses at $width / $scale, income $income',
      (tester) async {
        await tester.runAsync(() async {
          await save('Income', TransactionType.income, income);
          await save('Spend', TransactionType.expense, 85050);
          await save('Saved', TransactionType.savings, 25000);
        });
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await open(tester);
        final [expenses, incomeCard, savings] = [
          for (final key in ['expenses', 'income', 'savings'])
            tester.getRect(find.byKey(ValueKey('summary-$key'))),
        ];
        expect(expenses.left, 16);
        expect(expenses.right, width - 16);
        expect(incomeCard.top, expenses.bottom + 12);
        if (sideBySide) {
          expect(savings.top, incomeCard.top);
          expect(savings.left, incomeCard.right + 12);
          expect(savings.width, incomeCard.width);
          // Savings left adds a line; Income stretches to match.
          expect(savings.height, incomeCard.height);
        } else {
          expect(savings.top, incomeCard.bottom + 12);
          expect(incomeCard.width, expenses.width);
        }
        final label = tester.getRect(
          find.descendant(
            of: find.byKey(const ValueKey('summary-expenses')),
            matching: find.text('Expenses'),
          ),
        );
        final badge = tester.getRect(find.byKey(const Key('income-share')));
        if (scale == 1) {
          // The badge sits at the top right, beside the label.
          expect(badge.right, expenses.right - 16);
          expect(badge.center.dy, closeTo(label.center.dy, 1));
        } else {
          expect(badge.top, greaterThan(label.bottom));
        }
        if (scale == 1) {
          for (final (key, size) in [
            ('expenses', 24.0),
            ('income', 20.0),
            ('savings', 20.0),
          ]) {
            // The amount follows the label and, on Expenses, the badge.
            final amount = find
                .descendant(
                  of: find.byKey(ValueKey('summary-$key')),
                  matching: find.byType(Text),
                )
                .at(key == 'expenses' ? 2 : 1);
            expect(tester.widget<Text>(amount).style?.fontSize, size);
            expect(tester.getSize(amount).height, lessThan(size * 2));
          }
        }
        expect(tester.takeException(), isNull);
        await close(tester);
      },
    );
  }

  testWidgets('Month and range controls match the profile selector', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await open(tester);
    // The nearest Material belongs to the icon button itself.
    Finder control(String tooltip) => find
        .ancestor(of: find.byTooltip(tooltip), matching: find.byType(Material))
        .at(1);
    void expectBorder(String tooltip) => expect(
      tester.widget<Material>(control(tooltip)).shape,
      Theme.of(tester.element(control(tooltip)))
          .inputDecorationTheme
          .enabledBorder,
    );
    expectBorder('Previous month');
    final profile = tester.getRect(find.byType(ProfileSelector));
    final month = tester.getRect(control('Previous month'));
    expect(month.top, profile.top);
    expect(month.height, profile.height);

    await tester.tap(find.byKey(const Key('dashboard-tab-1')));
    await settle(tester);
    expectBorder('Previous month');
    expect(
      tester.getRect(find.widgetWithText(ChoiceChip, 'All')).top -
          tester.getRect(control('Previous month')).bottom,
      16,
    );
    await tester.tap(find.byTooltip('Filter and sort transactions'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Year'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 20));
    await settle(tester);
    expectBorder('Previous year');
    final year = tester.getRect(control('Previous year'));
    expect(year.height, month.height);
    ProviderScope.containerOf(tester.element(find.byType(DashboardPage)))
        .read(transactionScopeProvider('a').notifier)
        .setDates(DateScope.custom(DateTime(2026), DateTime(2026, 2)));
    await settle(tester);
    expectBorder('Back to monthly view');
    expect(tester.getRect(control('Back to monthly view')), year);
    await close(tester);
  });

  testWidgets(
    'Actual totals include savings, recent entries are newest first and View all opens filtered history',
    (tester) async {
      await tester.runAsync(() async {
        await save('Paycheck', TransactionType.income, 100000);
        await save('Invested', TransactionType.savings, 20000, day: 2);
        for (var index = 0; index < 5; index++) {
          await save(
            'Purchase $index',
            TransactionType.expense,
            1000,
            day: index + 3,
          );
        }
      });
      await open(tester);
      expect(find.text(r'$750.00'), findsNothing);
      expect(find.byKey(const Key('monthly-summary')), findsNothing);
      await tester.tap(find.byKey(const Key('dashboard-tab-2')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('monthly-summary')),
        200,
      );
      expect(findSummaryRow('Income', r'$1,000.00'), findsOneWidget);
      expect(findSummaryRow('Expenses', r'$50.00'), findsOneWidget);
      expect(findSummaryRow('Savings', r'$200.00'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('remaining-amount'))).data,
        r'$750.00',
      );
      await tester.tap(find.byKey(const Key('dashboard-tab-0')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.byType(SpendingOverview), 200);
      expect(find.byType(PieChart), findsOneWidget);
      final overview = tester.widget<SpendingOverview>(
        find.byType(SpendingOverview),
      );
      expect(overview.analytics.expenseMinor, BigInt.from(5000));
      await tester.scrollUntilVisible(find.text('View all'), 200);
      final recentHeader = find
          .ancestor(
            of: find.text('Recent transactions'),
            matching: find.byType(Row),
          )
          .first;
      expect(
        find.descendant(of: recentHeader, matching: find.byType(Chip)),
        findsNothing,
      );
      expect(
        find.descendant(of: recentHeader, matching: find.text('View all')),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('View all'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View all'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Dismiss hint'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Purchase 4'), 200);
      final first = tester.widgetList<ListTile>(find.byType(ListTile)).first;
      expect((first.title! as Text).data, 'Groceries');
      expect(
        find.descendant(
          of: find.byWidget(first),
          matching: find.text('Purchase 4'),
        ),
        findsOneWidget,
      );
      await tester.drag(find.byType(ListView).first, const Offset(0, 1500));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Savings'));
      await tester.pumpAndSettle();
      expect(find.text('Invested'), findsOneWidget);
      expect(find.text('Purchase 4'), findsNothing);
      await tester.tap(find.text('Invested'));
      await tester.pumpAndSettle();
      expect(find.text('Edit transaction'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardEmptyState), findsOneWidget);
      await close(tester);
    },
  );

  testWidgets(
    'Remaining balance is truthful without income and expenses are charted',
    (tester) async {
      await tester.runAsync(() => save('Bill', TransactionType.expense, 2500));
      await open(tester);
      await tester.scrollUntilVisible(find.byType(SpendingOverview), 200);
      final chart = tester.widget<PieChart>(find.byType(PieChart));
      expect(chart.data.sections.single.value, 100);
      await tester.tap(find.byKey(const Key('dashboard-tab-2')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('monthly-summary')),
        200,
      );
      expect(findSummaryRow('Income', r'$0.00'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('remaining-amount'))).data,
        r'-$25.00',
      );
      await close(tester);
    },
  );

  testWidgets(
    'Navigation keeps management out of Home and every destination is functional',
    (tester) async {
      await open(tester);
      expect(find.text('Delete profile'), findsNothing);
      expect(find.text('Manage categories'), findsNothing);
      await tester.tap(find.byKey(const Key('dashboard-tab-3')));
      await tester.pumpAndSettle();
      // The page title and the bottom bar label.
      expect(find.text('Settings'), findsNWidgets(2));
      await tester.tap(find.byKey(const Key('manage-categories')));
      await settle(tester);
      expect(find.byType(CategoryManagerPage), findsOneWidget);
      expect(find.text('Add category'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(CategoryManagerPage), findsNothing);
      await tester.tap(find.text('Scheduled transactions'));
      await settle(tester);
      expect(find.text('Add schedule'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard-tab-2')));
      await tester.pumpAndSettle();
      expect(find.text('Stats'), findsWidgets);
      await tester.scrollUntilVisible(find.text('Monthly budget'), 200);
      expect(find.text('Monthly budget'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Set monthly budget'), 100);
      await tester.ensureVisible(find.text('Set monthly budget'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Set monthly budget'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(3));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add-transaction')));
      await tester.pumpAndSettle();
      expect(find.text('Add transaction'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await close(tester);
    },
  );

  testWidgets(
    'Aggregate overflow stays visible on Home and Budget without hiding history',
    (tester) async {
      await tester.runAsync(() async {
        await save('First income', TransactionType.income, 9223372036854775807);
        await save('Second income', TransactionType.income, 1, day: 2);
      });
      await open(tester);
      expect(find.textContaining('Monthly totals exceed'), findsOneWidget);
      expect(find.byType(DashboardSummaryCard), findsNothing);
      expect(find.byKey(const Key('monthly-summary')), findsNothing);
      await tester.tap(find.byKey(const Key('dashboard-tab-2')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Monthly totals exceed'), findsOneWidget);
      expect(find.byKey(const Key('monthly-summary')), findsNothing);
      await tester.tap(find.byKey(const Key('dashboard-tab-1')));
      await tester.pumpAndSettle();
      expect(find.text('Second income'), findsOneWidget);
      await tester.tap(find.text('Second income'));
      await tester.pumpAndSettle();
      expect(find.text('Edit transaction'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await close(tester);
    },
  );

  testWidgets('A category without a note is centered in an equally tall row', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await save('noted', TransactionType.expense, 500);
      await LocalTransactionRepository(db).save(
        FinancialTransaction(
          id: 'bare',
          profileId: 'a',
          amountMinor: 700,
          type: TransactionType.income,
          categoryId: 'salary',
          occurredAt: DateTime(today.year, today.month, 1, 8),
        ),
      );
    });
    await open(tester);
    Finder card(String id) => find
        .ancestor(
          of: find.byKey(ValueKey('transaction-amount-$id')),
          matching: find.byType(Card),
        )
        .first;
    await tester.scrollUntilVisible(card('bare'), 200);
    await tester.pumpAndSettle();
    final title = find.descendant(
      of: card('bare'),
      matching: find.text('Salary'),
    );
    expect(
      tester.getCenter(title).dy,
      moreOrLessEquals(tester.getCenter(card('bare')).dy, epsilon: 1),
    );
    expect(
      tester.getSize(card('bare')).height,
      tester.getSize(card('noted')).height,
    );
    await close(tester);
  });

  testWidgets('A transaction row has its category color and readable text', (
    tester,
  ) async {
    await tester.runAsync(() => save('Fruit', TransactionType.expense, 500));
    await open(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-1')));
    await settle(tester);
    final amount = find.byKey(const ValueKey('transaction-amount-Fruit'));
    final card = find.ancestor(of: amount, matching: find.byType(Card));
    final avatar = find.descendant(
      of: card,
      matching: find.byType(CategoryAvatar),
    );
    final theme = Theme.of(tester.element(amount));
    expect(
      tester.widget<Card>(card).color,
      CategoryAvatar.rowTint(
        theme.colorScheme,
        tester.widget<CategoryAvatar>(avatar).colorArgb,
      ),
    );
    expect(
      tester.widget<Text>(amount).style?.color,
      theme.extension<AppSemanticColors>()!.onExpenseContainer,
    );
    expect(
      DefaultTextStyle.of(tester.element(find.text('Fruit'))).style.color,
      theme.textTheme.bodyLarge!.color,
    );
    await close(tester);
  });

  // 369dp is a common phone width, narrower than the 390dp design size.
  for (final width in [369.0, 390.0]) {
    testWidgets('Date sits below a right-aligned amount at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(
        () => save('Coffee', TransactionType.expense, 1250, day: today.day),
      );
      await open(tester);
      // The profile and month pickers share a row.
      expect(
        tester.getCenter(find.byType(ProfileSelector)).dy,
        closeTo(
          tester.getCenter(find.text(DateFormat.yMMM().format(today))).dy,
          1,
        ),
      );
      for (final tab in [0, 1]) {
        if (tab == 1) {
          await tester.tap(find.byKey(const Key('dashboard-tab-1')));
          await tester.pumpAndSettle();
        }
        final date = find.byKey(const ValueKey('transaction-date-Coffee'));
        final amount = find.byKey(const ValueKey('transaction-amount-Coffee'));
        await tester.scrollUntilVisible(date, 100);
        await tester.pumpAndSettle();
        final time = DateFormat.jm().format(
          DateTime(today.year, today.month, today.day, 9),
        );
        expect(tester.widget<Text>(date).data, tab == 0 ? 'Today' : time);
        final tooltip = tester.widget<Tooltip>(
          find.ancestor(of: date, matching: find.byType(Tooltip)),
        );
        expect(
          tooltip.message,
          DateFormat.yMMMd().add_jm().format(
            DateTime(today.year, today.month, today.day, 9),
          ),
        );
        expect(
          tester.getRect(date).top,
          greaterThanOrEqualTo(tester.getRect(amount).bottom),
        );
        expect(
          tester.getRect(date).right,
          closeTo(tester.getRect(amount).right, 1),
        );
        final rowFinder = find.ancestor(
          of: date,
          matching: find.byType(ListTile),
        );
        final row = tester.widget<ListTile>(rowFinder);
        expect(
          find.descendant(of: find.byWidget(row.trailing!), matching: date),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byWidget(row.subtitle!),
            matching: find.text('Coffee'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: find.byWidget(row.subtitle!), matching: date),
          findsNothing,
        );
        expect(row.contentPadding, const EdgeInsets.symmetric(horizontal: 16));
        expect(
          tester.getRect(find.byWidget(row.leading!)).left -
              tester.getRect(rowFinder).left,
          closeTo(16, 0.1),
        );
        expect(tester.getSize(rowFinder).height, inInclusiveRange(48, 84));
        expect(row.onTap, isNotNull);
        expect(tester.takeException(), isNull);
      }
      await close(tester);
    });
  }

  testWidgets(
    'Home keeps tap-to-edit without delete; Transactions deletes by swipe',
    (tester) async {
      await tester.runAsync(
        () => save('Coffee', TransactionType.expense, 1250),
      );
      await open(tester);
      await tester.scrollUntilVisible(find.text('Coffee'), 100);
      await tester.ensureVisible(find.text('Coffee'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
      await tester.tap(find.text('Coffee'));
      await tester.pumpAndSettle();
      expect(find.text('Edit transaction'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard-tab-1')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Coffee'), 100);
      await tester.tap(find.text('Coffee'));
      await tester.pumpAndSettle();
      expect(find.text('Edit transaction'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
      expect(find.byTooltip('Delete Coffee'), findsNothing);
      // Our own background fills behind the rounded card only while swiping.
      final background = find.byKey(const Key('swipe-delete-background'));
      final swipe = await tester.startGesture(
        tester.getCenter(find.text('Coffee')),
      );
      await swipe.moveBy(const Offset(-40, 0));
      await swipe.moveBy(const Offset(-40, 0));
      await tester.pump();
      expect(background, findsOneWidget);
      expect(
        tester.widget<Dismissible>(find.byType(Dismissible)).background,
        isNull,
      );
      await swipe.moveBy(const Offset(80, 0));
      await swipe.up();
      await tester.pumpAndSettle();
      expect(background, findsNothing);
      await tester.drag(find.text('Coffee'), const Offset(-500, 0));
      await settle(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Coffee'), findsNothing);
      expect(find.text('Transaction deleted.'), findsOneWidget);
      final rows = await tester.runAsync(
        () => LocalTransactionRepository(db).watchAll('a').first,
      );
      expect(rows, isEmpty);
      await close(tester);
    },
  );

  Future<void> addOtherProfile(WidgetTester tester) => tester.runAsync(
    () => LocalProfileRepository(db).create(
      const LocalProfile(
        id: 'b',
        name: 'Other',
        currencyCode: 'EUR',
        currencyScale: 2,
      ),
    ),
  );

  /// Opens Transactions and swipes each of [ids] away in turn.
  Future<void> swipeAway(WidgetTester tester, List<String> ids) async {
    await tester.tap(find.byKey(const Key('dashboard-tab-1')));
    await settle(tester);
    for (final id in ids) {
      await tester.scrollUntilVisible(find.text(id), 100);
      await tester.ensureVisible(find.text(id));
      await tester.pumpAndSettle();
      await tester.drag(find.text(id), const Offset(-500, 0));
      await settle(tester);
    }
  }

  Future<List<FinancialTransaction>> stored(
    WidgetTester tester, [
    String profileId = 'a',
  ]) async => (await tester.runAsync(
    () => LocalTransactionRepository(db).watchAll(profileId).first,
  ))!;

  testWidgets('Undo brings a swiped entry back as it was', (tester) async {
    await tester.runAsync(
      () => save('Coffee', TransactionType.expense, 1250, day: 2),
    );
    await open(tester);
    final before = (await stored(tester)).single;
    await swipeAway(tester, ['Coffee']);
    expect(await stored(tester), isEmpty);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(find.text('Coffee'), findsOneWidget);
    final after = (await stored(tester)).single;
    expect(after.id, before.id);
    expect(after.notes, before.notes);
    expect(after.amountMinor, before.amountMinor);
    expect(after.categoryId, before.categoryId);
    expect(after.occurredAt, before.occurredAt);
    await close(tester);
  });

  testWidgets('Undo restores only the latest of two deletions', (tester) async {
    await tester.runAsync(() async {
      await save('Coffee', TransactionType.expense, 100, day: 2);
      await save('Lunch', TransactionType.expense, 200);
    });
    await open(tester);
    await swipeAway(tester, ['Coffee']);
    // The next row does not take over the removed row's swipe.
    expect(find.byKey(const Key('swipe-delete-background')), findsNothing);
    await tester.drag(find.text('Lunch'), const Offset(-500, 0));
    await settle(tester);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect((await stored(tester)).map((row) => row.id), ['Lunch']);
    expect(find.text('Undo'), findsNothing);
    await close(tester);
  });

  for (final accessible in [false, true]) {
    testWidgets(
      'The Undo message ${accessible ? 'stays for a screen reader' : 'leaves'}',
      (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(accessibleNavigation: accessible);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await tester.runAsync(
          () => save('Coffee', TransactionType.expense, 100),
        );
        await open(tester);
        await swipeAway(tester, ['Coffee']);
        await tester.pump(const Duration(seconds: 5));
        expect(find.text('Undo'), findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(find.text('Undo'), accessible ? findsOneWidget : findsNothing);
        await close(tester);
      },
    );
  }

  testWidgets('A failed deletion brings the row back', (tester) async {
    await tester.runAsync(() async {
      await save('Coffee', TransactionType.expense, 100);
      await db.customStatement(
        'CREATE TRIGGER reject_delete BEFORE UPDATE ON transactions '
        "BEGIN SELECT RAISE(ABORT, 'rejected'); END",
      );
    });
    await open(tester);
    await swipeAway(tester, ['Coffee']);
    expect(find.text('Coffee'), findsOneWidget);
    expect(find.textContaining('Could not delete transaction'), findsOneWidget);
    expect(find.text('Undo'), findsNothing);
    await close(tester);
  });

  testWidgets('Undo after switching profile restores to the original one', (
    tester,
  ) async {
    await addOtherProfile(tester);
    await tester.runAsync(() => save('Coffee', TransactionType.expense, 100));
    await open(tester);
    await swipeAway(tester, ['Coffee']);
    await tester.tap(find.byKey(const Key('dashboard-tab-0')));
    await settle(tester);
    await tester.drag(find.byType(ListView), const Offset(0, 1000));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ProfileSelector));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other (EUR)').last);
    await settle(tester);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect((await stored(tester)).single.id, 'Coffee');
    expect(await stored(tester, 'b'), isEmpty);
    await close(tester);
  });

  testWidgets('The Undo message leaves the bottom bar usable', (tester) async {
    await tester.runAsync(() => save('Coffee', TransactionType.expense, 100));
    await open(tester);
    await swipeAway(tester, ['Coffee']);
    expect(
      tester.getRect(find.byType(SnackBar)).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(DashboardBottomBar)).top),
    );
    await tester.tap(find.byKey(const Key('add-transaction')));
    await tester.pumpAndSettle();
    expect(find.text('Add transaction'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Home lists three preview cards under the section title', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (var index = 0; index < 4; index++) {
        await save(
          'Entry $index',
          TransactionType.expense,
          1250,
          day: index + 1,
        );
      }
    });
    await open(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('recent-transactions')),
      100,
    );
    final module = find.byKey(const Key('recent-transactions'));
    // The title is outside any card, and no card is inside another.
    expect(
      find.ancestor(
        of: find.text('Recent transactions'),
        matching: find.byType(Card),
      ),
      findsNothing,
    );
    expect(
      find.descendant(of: find.byType(Card), matching: find.byType(Card)),
      findsNothing,
    );
    // 24px from the card above to the title.
    expect(
      tester.getTopLeft(find.text('Recent transactions')).dy -
          tester.getBottomLeft(find.byKey(const Key('spending-overview'))).dy,
      closeTo(24, 1),
    );
    expect(
      find.descendant(of: module, matching: find.text('Recent transactions')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: module, matching: find.text('View all')),
      findsOneWidget,
    );
    final rows = find.descendant(of: module, matching: find.byType(ListTile));
    expect(rows, findsNWidgets(3));
    final cards = find.descendant(of: module, matching: find.byType(Card));
    expect(cards, findsNWidgets(3));
    for (final card in tester.widgetList<Card>(cards)) {
      expect(card.margin, EdgeInsets.zero);
    }
    // Row ripples follow the card's rounded corners.
    final surface = find.descendant(
      of: cards.first,
      matching: find.byType(Material),
    );
    expect(tester.widget<Material>(surface.first).clipBehavior, Clip.antiAlias);
    final viewAll = tester.getSize(find.widgetWithText(TextButton, 'View all'));
    expect(viewAll.width, greaterThanOrEqualTo(48));
    expect(viewAll.height, greaterThanOrEqualTo(48));
    final tiles = rows.evaluate().toList();
    for (var index = 1; index < tiles.length; index++) {
      expect(
        tester.getRect(find.byWidget(tiles[index].widget)).top -
            tester.getRect(find.byWidget(tiles[index - 1].widget)).bottom,
        closeTo(8, 0.1),
      );
    }
    await tester.ensureVisible(find.text('View all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View all'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recent-transactions')), findsNothing);
    expect(find.text('Entry 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  for (final populated in [false, true]) {
    testWidgets(
      'No generic footer on Home or Transactions (populated: $populated)',
      (tester) async {
        if (populated) {
          await tester.runAsync(
            () => save('Coffee', TransactionType.expense, 1250),
          );
        }
        await open(tester);
        for (final tab in [0, 1]) {
          await tester.tap(find.byKey(ValueKey('dashboard-tab-$tab')));
          await tester.pumpAndSettle();
          await tester.drag(
            find.byType(ListView).first,
            const Offset(0, -3000),
          );
          await tester.pumpAndSettle();
          expect(
            find.text('Keeping your money calm, intentional, and friendly.'),
            findsNothing,
          );
          if (populated) {
            expect(find.text('Coffee'), findsOneWidget);
          } else {
            expect(find.text('Add first transaction'), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        }
        await close(tester);
      },
    );
  }

  testWidgets(
    'Dashboard cards follow content, empty-state and list-row spacing rules',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await open(tester);
      void checkCards() {
        for (final card in tester.widgetList<Card>(find.byType(Card))) {
          expect(card.margin, EdgeInsets.zero);
          if (card.child case final Padding padding) {
            expect(
              padding.padding,
              card.key == const Key('dashboard-empty')
                  ? const EdgeInsets.all(24)
                  : const EdgeInsets.all(16),
            );
          }
        }
      }

      checkCards();
      await tester.scrollUntilVisible(find.byType(DashboardEmptyState), 200);
      checkCards();
      expect(
        find.descendant(
          of: find.byType(DashboardEmptyState),
          matching: find.byType(MascotImage),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('dashboard-tab-3')));
      await tester.pumpAndSettle();
      final toggle = find.byKey(const Key('automatic-unused-savings'));
      await tester.scrollUntilVisible(toggle, 100);
      expect(
        tester.widget<SwitchListTile>(toggle).contentPadding,
        const EdgeInsets.symmetric(horizontal: 16),
      );
      checkCards();
      await tester.tap(find.byKey(const Key('dashboard-tab-2')));
      await tester.pumpAndSettle();
      checkCards();
      await tester.scrollUntilVisible(find.text('Set monthly budget'), 200);
      await tester.ensureVisible(find.text('Set monthly budget'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Set monthly budget'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save budget'));
      await settle(tester);
      for (final label in ['Needs · 50%', 'Wants · 30%', 'Savings · 20%']) {
        await tester.scrollUntilVisible(find.text(label), 100);
        checkCards();
        final cardFinder = find.ancestor(
          of: find.text(label),
          matching: find.byType(Card),
        );
        // All buckets share the one budget card.
        expect(
          find.ancestor(
            of: cardFinder,
            matching: find.byKey(const Key('monthly-budget')),
          ),
          findsOneWidget,
        );
        expect(tester.getRect(cardFinder).left, closeTo(16, 0.1));
        expect(
          tester.getRect(cardFinder).right,
          closeTo(tester.view.physicalSize.width - 16, 0.1),
        );
      }
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  testWidgets(
    'Budget deletion asks first, then falls back to earlier standard budgets',
    (tester) async {
      BudgetRule budget(int offset, List<int> bps, {bool custom = false}) =>
          BudgetRule(
            id: 'budget$offset',
            profileId: 'a',
            name: 'Monthly',
            month: DateTime(today.year, today.month + offset),
            buckets: [
              for (final (index, value) in bps.indexed)
                BudgetBucket(
                  id: custom
                      ? 'custom$index'
                      : ['needs', 'wants', 'savings'][index],
                  name: ['Needs', 'Wants', 'Savings'][index],
                  allocationBps: value,
                ),
            ],
          );
      final budgets = LocalBudgetRepository(db);
      await tester.runAsync(() async {
        await budgets.save(budget(-3, [4000, 4000, 2000]));
        await budgets.save(budget(-2, [7000, 2000, 1000]));
        await budgets.save(budget(-1, [9000, 1000], custom: true));
        await budgets.save(budget(0, [6000, 3000, 1000]));
        await budgets.save(budget(1, [1000, 1000, 8000]));
      });
      await open(tester);
      await tester.tap(find.byKey(const Key('dashboard-tab-2')));
      await settle(tester);
      final delete = find.byTooltip('Delete budget');
      expect(find.text('Set monthly budget'), findsNothing);
      await tester.scrollUntilVisible(find.text('Needs · 60%'), 200);
      await tester.ensureVisible(delete);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byIcon(Icons.delete_outline_rounded)).right,
        closeTo(
          tester.getRect(find.byKey(const Key('monthly-budget'))).right - 16,
          0.1,
        ),
      );
      await tester.tap(find.byTooltip('Edit monthly budget'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(3));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(delete);
      await tester.pumpAndSettle();
      expectDestructive(tester, 'Delete');
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(
        await tester.runAsync(() => budgets.watchBudgets('a').first),
        hasLength(5),
      );
      await tester.tap(delete);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await settle(tester);
      Future<List<String>> remaining() async => [
        for (final row in (await tester.runAsync(
          () => budgets.watchBudgets('a').first,
        ))!)
          row.id,
      ];
      expect(await remaining(), [
        'budget-3',
        'budget-2',
        'budget-1',
        'budget1',
      ]);
      // The custom budget of last month is skipped.
      for (final (offset, needs) in [(-2, 70), (-3, 40)]) {
        expect(find.text('Needs · $needs%'), findsOneWidget);
        await tester.ensureVisible(delete);
        await tester.pumpAndSettle();
        await tester.tap(delete);
        await tester.pumpAndSettle();
        final month = DateFormat.yMMMM().format(
          DateTime(today.year, today.month + offset),
        );
        expect(
          find.textContaining('Delete the budget set in $month?'),
          findsOneWidget,
        );
        await tester.tap(find.text('Delete'));
        await settle(tester);
      }
      expect(delete, findsNothing);
      expect(find.text('Set monthly budget'), findsOneWidget);
      expect(await remaining(), ['budget-1', 'budget1']);
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  testWidgets('A month without a budget uses the earlier one until edited', (
    tester,
  ) async {
    final budgets = LocalBudgetRepository(db);
    final earlier = DateTime(today.year, today.month - 2);
    await tester.runAsync(() async {
      await budgets.save(
        BudgetRule(
          id: 'earlier',
          profileId: 'a',
          name: 'Monthly',
          month: earlier,
          buckets: [
            BudgetBucket(id: 'needs', name: 'Needs', allocationBps: 6000),
            BudgetBucket(id: 'wants', name: 'Wants', allocationBps: 3000),
            BudgetBucket(id: 'savings', name: 'Savings', allocationBps: 1000),
          ],
        ),
      );
      await save('Income', TransactionType.income, 100000);
      await save('Food', TransactionType.expense, 4000);
    });
    await open(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-2')));
    await settle(tester);
    await tester.scrollUntilVisible(find.text(r'$40.00 of $600.00'), 200);
    expect(find.text('Set monthly budget'), findsNothing);

    final edit = find.byTooltip('Edit monthly budget');
    await tester.ensureVisible(edit);
    await tester.pumpAndSettle();
    await tester.tap(edit);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Needs (%)'), '50');
    await tester.enterText(find.widgetWithText(TextField, 'Wants (%)'), '40');
    await tester.tap(find.text('Save budget'));
    await settle(tester);
    expect(find.text(r'$40.00 of $500.00'), findsOneWidget);
    final saved = (await tester.runAsync(
      () => budgets.watchBudgets('a').first,
    ))!;
    expect(
      [
        for (final rule in saved)
          (rule.month, rule.buckets.first.allocationBps),
      ],
      [(earlier, 6000), (DateTime(today.year, today.month), 5000)],
    );
    await close(tester);
  });

  testWidgets(
    'Budget progress follows the current classification of each category',
    (tester) async {
      final categoryStore = LocalCategoryRepository(db);
      Future<void> classify(String bucket) => categoryStore.save(
        'a',
        TransactionCategory(
          id: 'pets',
          name: 'Pets',
          type: TransactionType.expense,
          iconKey: 'restaurant',
          colorArgb: 0xFFF9BE85,
          defaultBudgetBucket: bucket,
        ),
      );
      await tester.runAsync(() async {
        await LocalBudgetRepository(db).save(
          BudgetRule(
            id: 'budget',
            profileId: 'a',
            name: 'Monthly',
            month: today,
            buckets: [
              BudgetBucket(id: 'needs', name: 'Needs', allocationBps: 5000),
              BudgetBucket(id: 'wants', name: 'Wants', allocationBps: 3000),
              BudgetBucket(id: 'savings', name: 'Savings', allocationBps: 2000),
            ],
          ),
        );
        await save('salary', TransactionType.income, 100000);
        // Created after the budget was saved.
        await classify('wants');
        await LocalTransactionRepository(db).save(
          FinancialTransaction(
            id: 'vet',
            profileId: 'a',
            amountMinor: 4000,
            type: TransactionType.expense,
            categoryId: 'pets',
            occurredAt: DateTime(today.year, today.month, 1, 9),
          ),
        );
      });
      await open(tester);
      await tester.tap(find.byKey(const Key('dashboard-tab-2')));
      await settle(tester);
      await tester.scrollUntilVisible(find.text(r'$40.00 of $300.00'), 200);
      await tester.runAsync(() => classify('needs'));
      await settle(tester);
      await tester.scrollUntilVisible(find.text(r'$40.00 of $500.00'), -100);
      expect(find.text(r'$0.00 of $300.00'), findsOneWidget);
      expect(find.text(r'$460.00 left'), findsOneWidget);
      expect(find.textContaining('Unallocated'), findsNothing);
      await close(tester);
    },
  );

  testWidgets('Savings progress shows in Stats with detail, not on Home', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await LocalBudgetRepository(db).save(
        BudgetRule(
          id: 'budget',
          profileId: 'a',
          name: 'Monthly',
          month: today,
          buckets: [
            BudgetBucket(id: 'needs', name: 'Needs', allocationBps: 5000),
            BudgetBucket(id: 'wants', name: 'Wants', allocationBps: 3000),
            BudgetBucket(id: 'savings', name: 'Savings', allocationBps: 2000),
          ],
        ),
      );
      await save('Income', TransactionType.income, 100000);
      await save('Saved', TransactionType.savings, 5000);
    });
    await open(tester);
    expect(find.byType(SavingsProgressRow), findsNothing);
    expect(find.bySemanticsLabel('Savings progress'), findsNothing);
    await tester.tap(find.byKey(const Key('dashboard-tab-2')));
    await settle(tester);
    await tester.scrollUntilVisible(find.text(r'$50.00 of $200.00'), 200);
    expect(find.text(r'$150.00 to go'), findsOneWidget);
    await tester.ensureVisible(find.text('Wants · 30%'));
    await tester.pumpAndSettle();
    final tops = [
      for (final title in ['Needs · 50%', 'Wants · 30%', 'Savings · 20%'])
        tester.getTopLeft(find.text(title)).dy,
    ];
    expect(tops[0], lessThan(tops[1]));
    expect(tops[1], lessThan(tops[2]));
    for (final title in ['Needs · 50%', 'Wants · 30%']) {
      final card = find.ancestor(
        of: find.text(title),
        matching: find.byType(Card),
      );
      expect(tester.widget<Card>(card).color, isNull);
    }
    await close(tester);
  });

  testWidgets('A budget without a savings bucket shows no savings target', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await LocalBudgetRepository(db).save(
        BudgetRule(
          id: 'budget',
          profileId: 'a',
          name: 'Monthly',
          month: today,
          buckets: [
            BudgetBucket(id: 'custom', name: 'All', allocationBps: 10000),
          ],
        ),
      );
      await save('Saved', TransactionType.savings, 5000);
    });
    await open(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-2')));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text(r'$50.00 saved · This budget has no savings target'),
      200,
    );
    await close(tester);
  });

  testWidgets('Add starts on the viewed month and the recent category', (
    tester,
  ) async {
    await tester.runAsync(() => save('Seed', TransactionType.expense, 100));
    await open(tester);
    Future<void> expectAdd(DateTime? viewedMonth) async {
      await tester.tap(find.byKey(const Key('add-transaction')));
      await tester.pumpAndSettle();
      final form = tester.widget<TransactionDialog>(
        find.byType(TransactionDialog),
      );
      final expected = newTransactionDate(viewedMonth, DateTime.now());
      expect(DateUtils.isSameDay(form.initialDate, expected), isTrue);
      expect(form.recentCategoryIds, {TransactionType.expense: 'groceries'});
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    }

    final previous = DateTime(today.year, today.month - 1);
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    await expectAdd(previous);

    // Transactions has its own month, apart from Home's.
    await tester.tap(find.byKey(const Key('dashboard-tab-1')));
    await settle(tester);
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    ).read(transactionScopeProvider('a').notifier);
    final older = DateTime(today.year, today.month - 3);
    scope.setDates(DateScope.month(older));
    await settle(tester);
    await expectAdd(older);
    scope.setDates(DateScope.year(today.year - 1));
    await settle(tester);
    await expectAdd(null);
    await close(tester);
  });

  testWidgets('Date filter: year, custom range and back to month', (
    tester,
  ) async {
    final repository = LocalTransactionRepository(db);
    Future<void> saveAt(String id, DateTime at) => repository.save(
      FinancialTransaction(
        id: id,
        profileId: 'a',
        notes: id,
        amountMinor: 100,
        type: TransactionType.expense,
        categoryId: 'groceries',
        occurredAt: at,
      ),
    );
    await tester.runAsync(() async {
      await save('This month', TransactionType.expense, 100, day: 1);
      await saveAt('Last year', DateTime(today.year - 1, 3, 10, 9));
      await saveAt('Range start', DateTime(today.year - 2, 5, 1, 0, 0));
      await saveAt('Range end', DateTime(today.year - 2, 5, 3, 23, 59));
      await saveAt('Range after', DateTime(today.year - 2, 5, 4, 0, 0));
    });
    await open(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-1')));
    await tester.pumpAndSettle();
    expect(find.text('This month'), findsOneWidget);
    expect(find.text('Last year'), findsNothing);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    // Year opens on the year of the month in view, not on the current one.
    container
        .read(transactionScopeProvider('a').notifier)
        .setDates(DateScope.month(DateTime(today.year - 1, 11)));
    await settle(tester);
    expect(find.text('Last year'), findsNothing);
    await tester.tap(find.byTooltip('Filter and sort transactions'));
    await settle(tester);
    expect(find.widgetWithText(ChoiceChip, 'All time'), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Year'));
    await settle(tester);
    await tester.tap(find.text('Show 1 transaction'));
    await settle(tester);
    expect(find.text('${today.year - 1}'), findsOneWidget);
    expect(find.byTooltip('Previous month'), findsNothing);
    expect(find.text('Last year'), findsOneWidget);
    expect(find.text('This month'), findsNothing);

    await tester.tap(find.byTooltip('Next year'));
    await settle(tester);
    expect(find.text('${today.year}'), findsOneWidget);
    expect(find.text('This month'), findsOneWidget);
    expect(find.text('Last year'), findsNothing);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Previous year'));
      await settle(tester);
    }
    expect(find.text('${today.year - 2}'), findsOneWidget);
    expect(find.text('Range after'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Range start'), 200);
    await tester.scrollUntilVisible(
      find.byTooltip('Back to monthly view'),
      -200,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Back to monthly view'));
    await settle(tester);
    expect(find.text('This month'), findsOneWidget);
    expect(find.text(DateFormat.yMMM().format(today)), findsOneWidget);

    container
        .read(transactionScopeProvider('a').notifier)
        .setDates(
          DateScope.custom(
            DateTime(today.year - 2, 5, 3),
            DateTime(today.year - 2, 5, 1),
          ),
        );
    await settle(tester);
    expect(find.text('Range start'), findsOneWidget);
    expect(find.text('Range end'), findsOneWidget);
    expect(find.text('Range after'), findsNothing);
    expect(find.text('Last year'), findsNothing);
    expect(find.textContaining(' – '), findsOneWidget);

    await tester.tap(find.byTooltip('Back to monthly view'));
    await settle(tester);
    expect(find.text('This month'), findsOneWidget);
    expect(find.text('Range start'), findsNothing);
    expect(find.byTooltip('Previous month'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Transactions pages long histories with Load more', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (var i = 0; i < 105; i++) {
        await save('Row $i', TransactionType.expense, 100 + i);
      }
    });
    await open(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-1')));
    await settle(tester);
    await tester.tap(find.byTooltip('Dismiss hint'));
    await tester.pumpAndSettle();
    final more = find.text('Load more');
    await tester.scrollUntilVisible(
      more,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Row 0', skipOffstage: false), findsNothing);
    await tester.tap(more);
    await settle(tester);
    expect(find.text('Load more'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Row 0'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await close(tester);
  });

  testWidgets(
    'Category choices filter SQL results, counts and archived history',
    (tester) async {
      await tester.runAsync(() async {
        await save('Food purchase', TransactionType.expense, 100);
        await save('Monthly pay', TransactionType.income, 5000);
        await LocalTransactionRepository(db).save(
          FinancialTransaction(
            id: 'old-meal',
            profileId: 'a',
            notes: 'Old meal',
            amountMinor: 200,
            type: TransactionType.expense,
            categoryId: 'dining',
            occurredAt: DateTime(today.year, today.month, 2),
          ),
        );
        await LocalCategoryRepository(db)
            .setArchived(profileId: 'a', categoryId: 'dining', archived: true);
      });
      await open(tester);
      await tester.tap(find.byKey(const Key('dashboard-tab-1')));
      await settle(tester);
      await tester.tap(find.byTooltip('Filter and sort transactions'));
      await settle(tester);
      expect(find.text('Show 3 transactions'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('category-filter-dining')),
        findsNothing,
      );
      final groceries = find.byKey(const ValueKey('category-filter-groceries'));
      await tester.ensureVisible(groceries);
      await tester.pumpAndSettle();
      await tester.tap(groceries);
      await settle(tester);
      expect(find.text('Show 1 transaction'), findsOneWidget);
      await tester.ensureVisible(find.text('Show archived'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show archived'));
      await settle(tester);
      final dining = find.byKey(const ValueKey('category-filter-dining'));
      await tester.ensureVisible(dining);
      await tester.pumpAndSettle();
      await tester.tap(dining);
      await settle(tester);
      expect(find.text('Show 2 transactions'), findsOneWidget);
      await tester.tap(find.text('Show 2 transactions'));
      await settle(tester);
      expect(find.text('Old meal'), findsOneWidget);
      expect(find.text('Food purchase'), findsOneWidget);
      expect(find.text('Monthly pay'), findsNothing);
      expect(find.text('2'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Income'));
      await settle(tester);
      expect(find.text('Monthly pay'), findsOneWidget);
      expect(find.text('Food purchase'), findsNothing);
      expect(find.text('Old meal'), findsNothing);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(DashboardPage)),
      );
      expect(
        container.read(transactionScopeProvider('a')).filter.categoryIds,
        isEmpty,
      );
      await close(tester);
    },
  );

  testWidgets(
    'Filter sheet sorts, filters by type, counts, resets and badges',
    (tester) async {
      await tester.runAsync(() async {
        await save('Coffee', TransactionType.expense, 100, day: 1);
        await save('Market', TransactionType.expense, 300, day: 2);
        await save('Salary', TransactionType.income, 5000, day: 3);
      });
      await open(tester);
      await tester.tap(find.byKey(const Key('dashboard-tab-1')));
      await tester.pumpAndSettle();
      expect(find.byType(Badge), findsOneWidget);
      expect(find.text('1'), findsNothing);

      await tester.tap(find.byTooltip('Filter and sort transactions'));
      await settle(tester);
      expect(find.text('Filter & sort'), findsOneWidget);
      expect(find.text('Show 3 transactions'), findsOneWidget);
      final reset = find.widgetWithText(TextButton, 'Reset');
      expect(tester.widget<TextButton>(reset).onPressed, isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.widgetWithText(ChoiceChip, 'Expense'),
        ),
      );
      await settle(tester);
      expect(find.text('Show 2 transactions'), findsOneWidget);
      await tester.tap(find.text('Oldest first'));
      await settle(tester);
      expect(tester.widget<TextButton>(reset).onPressed, isNotNull);

      await tester.tap(reset);
      await settle(tester);
      expect(find.text('Show 3 transactions'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.widgetWithText(ChoiceChip, 'Income'),
        ),
      );
      await settle(tester);
      expect(find.text('Show 1 transaction'), findsOneWidget);
      await tester.tap(find.text('Show 1 transaction'));
      await settle(tester);
      expect(find.text('Salary'), findsWidgets);
      expect(find.text('Coffee'), findsNothing);
      expect(find.text('1'), findsOneWidget);
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Income'))
            .selected,
        isTrue,
      );
      await close(tester);
    },
  );

  testWidgets(
    'Transactions searches category and notes, sorts, clears, and keeps type filters',
    (tester) async {
      await tester.runAsync(() async {
        await save('Early coffee', TransactionType.expense, 100, day: 1);
        await save('Later market', TransactionType.expense, 300, day: 2);
        await save('Salary payment', TransactionType.income, 5000, day: 3);
      });
      await open(tester);
      await tester.tap(find.byKey(const Key('dashboard-tab-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Search transactions'));
      await tester.pumpAndSettle();
      final search = find.byType(TextField);
      await tester.enterText(search, ' COFFEE ');
      await tester.pumpAndSettle();
      expect(find.text('Early coffee'), findsOneWidget);
      expect(find.text('Later market'), findsNothing);
      await tester.enterText(search, r'$3.00');
      await tester.pumpAndSettle();
      expect(find.text('Later market'), findsOneWidget);
      expect(find.text('Early coffee'), findsNothing);
      await tester.enterText(search, 'groceries');
      await tester.pumpAndSettle();
      expect(find.text('Early coffee'), findsOneWidget);
      expect(find.text('Later market'), findsOneWidget);
      expect(find.text('Salary payment'), findsNothing);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Income'));
      await tester.pumpAndSettle();
      expect(find.text('No transactions match your filters.'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Salary payment'), findsOneWidget);
      await tester.tap(find.byTooltip('Close search'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Filter and sort transactions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oldest first'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show 3 transactions'));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
      await tester.tap(find.byTooltip('Dismiss hint'));
      await tester.pumpAndSettle();
      final first = tester.widgetList<ListTile>(find.byType(ListTile)).first;
      expect(
        find.descendant(
          of: find.byWidget(first),
          matching: find.text('Early coffee'),
        ),
        findsOneWidget,
      );
      await close(tester);
    },
  );

  testWidgets(
    'Transactions header: search and sort share the title row, pills, no profile picker, search replaces title',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(
        () => save('Coffee', TransactionType.expense, 1250),
      );
      await open(tester);
      await tester.tap(find.byKey(const Key('dashboard-tab-1')));
      await tester.pumpAndSettle();
      final title = find.text('Transactions').first;
      final searchButton = find.byTooltip('Search transactions');
      final sortButton = find.byTooltip('Filter and sort transactions');
      expect(
        tester.getCenter(searchButton).dy,
        closeTo(tester.getCenter(title).dy, 1),
      );
      expect(
        tester.getCenter(sortButton).dy,
        closeTo(tester.getCenter(title).dy, 1),
      );
      expect(
        tester.getRect(searchButton).right,
        lessThan(tester.getRect(sortButton).left + 1),
      );
      expect(find.byType(ProfileSelector), findsNothing);
      final month = tester.getRect(find.byTooltip('Previous month'));
      final pills = [
        for (final label in ['All', 'Income', 'Expense', 'Savings'])
          tester.getRect(find.widgetWithText(ChoiceChip, label)),
      ];
      expect(month.bottom, lessThan(pills.first.top));
      for (final pill in pills) {
        expect(pill.top, pills.first.top);
        expect(pill.right, lessThanOrEqualTo(390));
      }
      expect(
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'All')).shape,
        isA<StadiumBorder>(),
      );
      await tester.tap(searchButton);
      await tester.pumpAndSettle();
      final content = find.byKey(const ValueKey('dashboard-content-1'));
      expect(
        find.descendant(of: content, matching: find.text('Transactions')),
        findsNothing,
      );
      expect(find.byType(TextField), findsOneWidget);
      expect(tester.getRect(find.byType(TextField)).top, lessThan(month.top));
      await tester.tap(find.byTooltip('Close search'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: content, matching: find.text('Transactions')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  testWidgets('Swipe hint shows once per session and can be dismissed', (
    tester,
  ) async {
    await tester.runAsync(() => save('Coffee', TransactionType.expense, 1250));
    await open(tester);
    expect(find.byKey(const Key('swipe-hint')), findsNothing);
    await tester.tap(find.byKey(const Key('dashboard-tab-1')));
    await tester.pumpAndSettle();
    expect(find.text('Swipe left to delete. Tap to edit.'), findsOneWidget);
    final hint = find.byKey(const Key('swipe-hint'));
    expect(
      tester.widget<Card>(hint).color,
      Theme.of(tester.element(hint)).colorScheme.primaryContainer,
    );
    expect(
      tester.getRect(find.byIcon(Icons.close)).right,
      closeTo(tester.getRect(hint).right - 16, 0.1),
    );
    await tester.tap(find.byTooltip('Dismiss hint'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('swipe-hint')), findsNothing);
    await close(tester);
  });

  testWidgets(
    'Stats charts use only the selected profile and month with exact daily values',
    (tester) async {
      await tester.runAsync(() async {
        await save('Coffee', TransactionType.expense, 100, day: 1);
        await save('Lunch', TransactionType.expense, 300, day: 2);
        await save('Invested', TransactionType.savings, 10000, day: 2);
        await LocalTransactionRepository(db).save(
          FinancialTransaction(
            id: 'previous',
            profileId: 'a',
            amountMinor: 800,
            type: TransactionType.expense,
            categoryId: 'groceries',
            occurredAt: DateTime(today.year, today.month, 0, 12),
          ),
        );

        await LocalCategoryRepository(
          db,
        ).setArchived(profileId: 'a', categoryId: 'groceries', archived: true);
        await LocalProfileRepository(db).create(
          const LocalProfile(
            id: 'b',
            name: 'Other',
            currencyCode: 'USD',
            currencyScale: 2,
          ),
        );
        await LocalTransactionRepository(db).save(
          FinancialTransaction(
            id: 'other',
            profileId: 'b',
            amountMinor: 990000,
            type: TransactionType.expense,
            categoryId: 'groceries',
            occurredAt: DateTime(today.year, today.month, 1),
          ),
        );
      });
      await open(tester);
      await tester.tap(find.byKey(const Key('dashboard-tab-2')));
      await tester.pumpAndSettle();
      expect(find.text('Down 50% vs previous month.'), findsOneWidget);
      await tester.scrollUntilVisible(find.byType(SpendingOverview), 200);
      final overview = tester.widget<SpendingOverview>(
        find.byType(SpendingOverview),
      );
      expect(overview.analytics.expenseMinor, BigInt.from(400));
      expect(overview.analytics.categoryMinor, {'groceries': BigInt.from(400)});
      await tester.scrollUntilVisible(find.byType(LineChart), 200);
      final chart = tester.widget<LineChart>(find.byType(LineChart));
      expect(chart.data.lineBarsData.single.spots[0].y, closeTo(0.25, 0.00001));
      expect(chart.data.lineBarsData.single.spots[1].y, 1);
      // The running total stays level after the last entry, up to today.
      expect(chart.data.lineBarsData.single.spots.last.y, 1);
      expect(
        chart.data.lineBarsData.single.spots,
        hasLength(today.day < 2 ? 2 : today.day),
      );
      await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ExpenseStatsCard>(find.byType(ExpenseStatsCard))
            .analytics
            .expenseMinor,
        BigInt.from(800),
      );
      await close(tester);
    },
  );

  testWidgets('Stats shares filters and scopes, but leaves Home independent', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await save('Food', TransactionType.expense, 100);
      await save('Pay', TransactionType.income, 2000);
      await save('Saved', TransactionType.savings, 300);
      await LocalTransactionRepository(db).save(
        FinancialTransaction(
          id: 'old-food',
          profileId: 'a',
          notes: 'Old food',
          amountMinor: 500,
          type: TransactionType.expense,
          categoryId: 'groceries',
          // Another month of this year.
          occurredAt: DateTime(today.year, today.month == 1 ? 2 : 1, 2),
        ),
      );
    });
    await open(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-1')));
    await settle(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DashboardPage)),
    );
    final notifier = container.read(transactionScopeProvider('a').notifier);
    notifier.setDates(DateScope.year(today.year));
    notifier.setCategories({'groceries'});
    await settle(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-2')));
    await settle(tester);
    expect(find.text('${today.year}'), findsWidgets);
    expect(find.byTooltip('Previous year'), findsOneWidget);
    expect(find.byTooltip('Filter statistics'), findsOneWidget);
    expect(
      tester
          .widget<ExpenseStatsCard>(find.byType(ExpenseStatsCard))
          .analytics
          .expenseMinor,
      BigInt.from(600),
    );
    expect(find.textContaining('vs previous month'), findsNothing);
    notifier.setQuery('Old food');
    await settle(tester);
    expect(
      tester
          .widget<ExpenseStatsCard>(find.byType(ExpenseStatsCard))
          .analytics
          .expenseMinor,
      BigInt.from(500),
    );
    notifier.setQuery('');
    await settle(tester);
    await tester.scrollUntilVisible(find.byType(SpendingTrendChart), 200);
    expect(find.text('Monthly trend'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('monthly-summary')),
      200,
    );
    expect(findSummaryRow('Income', r'$0.00'), findsOneWidget);
    expect(findSummaryRow('Expenses', r'$6.00'), findsOneWidget);
    expect(find.text('Monthly budget'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Budget targets are available in Month view only.'),
      200,
    );
    notifier.setDates(
      DateScope.custom(
        DateTime(today.year, today.month),
        DateTime(today.year, today.month + 2, 0),
      ),
    );
    await settle(tester);
    await tester.scrollUntilVisible(find.byType(SpendingTrendChart), -200);
    expect(find.text('Weekly trend'), findsOneWidget);
    notifier.setDates(DateScope.month(today));
    notifier.setCategories(const []);
    notifier.setType(TransactionType.income);
    await settle(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('monthly-summary')),
      200,
    );
    expect(findSummaryRow('Income', r'$20.00'), findsOneWidget);
    expect(findSummaryRow('Expenses', r'$0.00'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Set monthly budget'), 200);
    await tester.tap(find.byKey(const Key('dashboard-tab-0')));
    await settle(tester);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('summary-expenses')),
        matching: find.text(r'-$1.00'),
      ),
      findsOneWidget,
    );
    await close(tester);
  });

  testWidgets('Stats can edit shared filters and month without changing Home', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await save('Income', TransactionType.income, 1000);
      await save('Expense', TransactionType.expense, 250);
    });
    await open(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-2')));
    await settle(tester);
    await tester.tap(find.byTooltip('Filter statistics'));
    await settle(tester);
    final sheetIncome = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.widgetWithText(ChoiceChip, 'Income'),
    );
    await tester.ensureVisible(sheetIncome);
    await tester.pumpAndSettle();
    await tester.tap(sheetIncome);
    await settle(tester);
    await tester.tap(find.text('Show 1 transaction'));
    await settle(tester);
    expect(
      tester
          .widget<ExpenseStatsCard>(find.byType(ExpenseStatsCard))
          .analytics
          .expenseMinor,
      BigInt.zero,
    );
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await settle(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-1')));
    await settle(tester);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Income'))
          .selected,
      isTrue,
    );
    await tester.tap(find.byKey(const Key('dashboard-tab-0')));
    await settle(tester);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('summary-expenses')),
        matching: find.text(r'-$2.50'),
      ),
      findsOneWidget,
    );
    await close(tester);
  });

  testWidgets('Stats search and savings totals respect the shared scope', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await save('Coffee', TransactionType.expense, 100);
      await save('Other expense', TransactionType.expense, 400);
      await save('Savings transfer', TransactionType.savings, 700);
    });
    await open(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-2')));
    await settle(tester);
    await tester.tap(find.byTooltip('Search statistics'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Coffee');
    await settle(tester);
    expect(
      tester
          .widget<ExpenseStatsCard>(find.byType(ExpenseStatsCard))
          .analytics
          .expenseMinor,
      BigInt.from(100),
    );
    await tester.tap(find.byTooltip('Close search'));
    await settle(tester);
    expect(
      tester
          .widget<ExpenseStatsCard>(find.byType(ExpenseStatsCard))
          .analytics
          .expenseMinor,
      BigInt.from(500),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DashboardPage)),
    );
    container
        .read(transactionScopeProvider('a').notifier)
        .setType(TransactionType.savings);
    await settle(tester);
    expect(
      tester
          .widget<ExpenseStatsCard>(find.byType(ExpenseStatsCard))
          .analytics
          .expenseMinor,
      BigInt.zero,
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('monthly-summary')),
      200,
    );
    expect(findSummaryRow('Savings', r'$7.00'), findsOneWidget);
    expect(findSummaryRow('Expenses', r'$0.00'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Stats shows each active filter as a removable chip', (
    tester,
  ) async {
    await tester.runAsync(() => save('Coffee', TransactionType.expense, 100));
    await open(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-2')));
    await settle(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DashboardPage)),
    );
    TransactionScope scope() => container.read(transactionScopeProvider('a'));
    final notifier = container.read(transactionScopeProvider('a').notifier);
    final notice = find.text('Not affected by filters');
    expect(find.byType(InputChip), findsNothing);
    expect(notice, findsNothing);

    notifier.setSort(TransactionSort.oldestFirst);
    notifier.setType(TransactionType.expense);
    notifier.setCategories(['dining', 'groceries']);
    await tester.tap(find.byTooltip('Search statistics'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Coffee');
    await settle(tester);
    expect(find.byType(InputChip), findsNWidgets(4));
    final page = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('monthly-budget')),
      200,
      scrollable: page,
    );
    expect(
      tester.getTopLeft(notice).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('monthly-budget'))).dy),
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, 3000));
    await settle(tester);

    await tester.tap(find.byTooltip('Remove Expense filter'));
    await settle(tester);
    expect(scope().filter.type, isNull);
    expect(scope().filter.categoryIds, {'dining', 'groceries'});

    await tester.tap(find.byTooltip('Remove Groceries filter'));
    await settle(tester);
    expect(scope().filter.categoryIds, {'dining'});

    await tester.tap(find.byTooltip('Remove “Coffee” filter'));
    await settle(tester);
    expect(scope().filter.query, isEmpty);
    expect(find.byType(TextField), findsNothing);

    notifier.setType(TransactionType.expense);
    await tester.tap(find.byTooltip('Search statistics'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Coffee');
    await settle(tester);
    await tester.tap(find.text('Clear'));
    await settle(tester);
    expect(scope().filter.matchesAllEntries, isTrue);
    expect(scope().sort, TransactionSort.oldestFirst);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(InputChip), findsNothing);
    expect(notice, findsNothing);

    // A year hides the budget, so without goals nothing needs the notice.
    notifier.setType(TransactionType.expense);
    notifier.setDates(DateScope.year(clock.now().year));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('Budget targets are available in Month view only.'),
      200,
    );
    expect(notice, findsNothing);
    await close(tester);
  });

  testWidgets('Transactions shows category and search chips but no type chip', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-1')));
    await settle(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DashboardPage)),
    );
    TransactionScope scope() => container.read(transactionScopeProvider('a'));
    final notifier = container.read(transactionScopeProvider('a').notifier);

    notifier.setType(TransactionType.expense);
    await settle(tester);
    expect(find.byType(InputChip), findsNothing);
    expect(find.text('Clear'), findsNothing);

    notifier.setCategories(['dining']);
    await tester.tap(find.byTooltip('Search transactions'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Coffee');
    await settle(tester);
    expect(find.byType(InputChip), findsNWidgets(2));
    expect(find.byTooltip('Remove Expense filter'), findsNothing);

    await tester.tap(find.byTooltip('Remove “Coffee” filter'));
    await settle(tester);
    expect(scope().filter.query, isEmpty);
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.text('Clear'));
    await settle(tester);
    expect(scope().filter.matchesAllEntries, isTrue);
    expect(find.byType(InputChip), findsNothing);
    await close(tester);
  });

  testWidgets(
    'Empty Stats uses honest placeholders and no fabricated charts or comparison',
    (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const Key('dashboard-tab-2')));
      await tester.pumpAndSettle();
      expect(
        find.text('No expenses recorded in the previous month to compare.'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(find.byType(SpendingTrendChart), 200);
      expect(
        find.text('Record an expense to see your daily trend.'),
        findsOneWidget,
      );
      expect(find.byType(LineChart), findsNothing);
      expect(find.byType(PieChart), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('monthly-summary')),
        200,
      );
      expect(findSummaryRow('Income', r'$0.00'), findsOneWidget);
      expect(findSummaryRow('Expenses', r'$0.00'), findsOneWidget);
      expect(findSummaryRow('Savings', r'$0.00'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('remaining-amount'))).data,
        r'$0.00',
      );
      await close(tester);
    },
  );

  testWidgets(
    'Chart segments use category colors and semantic descriptions expose exact amounts',
    (tester) async {
      await tester.runAsync(() async {
        for (final (id, category, amount) in [
          ('Food', 'groceries', 300),
          ('Ride', 'transport', 200),
          ('Home', 'housing', 100),
        ]) {
          await LocalTransactionRepository(db).save(
            FinancialTransaction(
              id: id,
              profileId: 'a',
              amountMinor: amount,
              type: TransactionType.expense,
              categoryId: category,
              occurredAt: DateTime(today.year, today.month, 1),
            ),
          );
        }
      });
      final semantics = tester.ensureSemantics();
      try {
        await open(tester);
        await tester.scrollUntilVisible(find.byType(PieChart), 200);
        await tester.pumpAndSettle();
        final pie = tester.widget<PieChart>(find.byType(PieChart));
        expect(pie.data.sections.map((entry) => entry.color), [
          const Color(0xFFA3D3A8),
          const Color(0xFF8CCFCB),
          const Color(0xFF93B7E0),
        ]);
        final dot = tester.widget<Container>(
          find
              .descendant(
                of: find.ancestor(
                  of: find.byKey(const ValueKey('legend-category-housing')),
                  matching: find.byType(Row),
                ),
                matching: find.byType(Container),
              )
              .first,
        );
        expect(
          (dot.decoration! as BoxDecoration).color,
          const Color(0xFF93B7E0),
        );
        expect(pie.data.sections.first.value, 50);
        expect(find.text('Groceries'), findsWidgets);
        expect(find.text(r'$3.00'), findsOneWidget);
        expect(find.text('50%'), findsOneWidget);
        expect(find.text('33%'), findsOneWidget);
        expect(find.text('17%'), findsOneWidget);
        expect(
          find.bySemanticsLabel(
            r'Total expenses: $6.00. Category breakdown follows.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('dashboard-tab-2')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.byType(LineChart), 200);
        final semanticsWidget = tester.widget<Semantics>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                (widget.properties.label?.startsWith('Daily expenses. ') ??
                    false),
          ),
        );
        expect(semanticsWidget.properties.label, contains(r'$6.00'));
        final chart = tester.widget<LineChart>(find.byType(LineChart));
        expect(chart.data.lineBarsData.single.color, AppColors.coral);
        expect(
          chart.data.lineBarsData.single.belowBarData.color,
          AppColors.coralLight,
        );
        await close(tester);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('Settings groups its rows under aligned section titles', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await open(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-3')));
    await settle(tester);
    final sections = {
      'Profile': [
        'Edit profile',
        'Create profile',
        'Automatically save unused money',
      ],
      'Manage': ['Manage categories', 'Scheduled transactions'],
      'App': ['Due reminders', 'Dark mode', 'Color palette'],
      'Backup': ['Back up data', 'Restore backup'],
      'Spreadsheet': ['Export transactions', 'Import transactions'],
    };
    double? cardBottom;
    for (final MapEntry(key: title, value: rows) in sections.entries) {
      final card = find.ancestor(
        of: find.text(rows.first),
        matching: find.byType(Card),
      );
      final shown = [
        for (final row in rows)
          tester
              .getTopLeft(find.descendant(of: card, matching: find.text(row)))
              .dy,
      ];
      expect(shown, [...shown]..sort(), reason: title);
      final titleRect = tester.getRect(find.text(title));
      final cardRect = tester.getRect(card);
      expect(titleRect.left, cardRect.left + 4, reason: title);
      expect(cardRect.top - titleRect.bottom, 12, reason: title);
      if (cardBottom != null) {
        expect(titleRect.top - cardBottom, 24, reason: title);
      }
      cardBottom = cardRect.bottom;
    }
    await close(tester);
  });

  testWidgets('Settings tab has a profile selector but no month controls', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-3')));
    await settle(tester);
    expect(find.text('Settings'), findsNWidgets(2));
    expect(find.byType(ProfileSelector), findsOneWidget);
    expect(find.byTooltip('Previous month'), findsNothing);
    expect(find.byTooltip('Next month'), findsNothing);
    expect(find.byTooltip('Settings and tracker management'), findsNothing);
    await close(tester);
  });

  Future<void> openSettingsTab(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('dashboard-tab-3')));
    await settle(tester);
  }

  Finder selected(String label) => find.descendant(
    of: find.byType(ProfileSelector),
    matching: find.text(label),
  );

  testWidgets('Only Home leaves the currency out of the closed selector', (
    tester,
  ) async {
    await open(tester);
    expect(selected('Personal'), findsOneWidget);
    expect(find.byTooltip('Personal (USD) - Llama'), findsOneWidget);
    await tester.tap(find.byType(ProfileSelector));
    await tester.pumpAndSettle();
    expect(find.text('Personal (USD)'), findsOneWidget);
    await tester.tap(find.text('Personal (USD)'));
    await tester.pumpAndSettle();
    await openSettingsTab(tester);
    expect(selected('Personal (USD)'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Editing from the Settings tab updates the selector', (
    tester,
  ) async {
    await open(tester);
    await openSettingsTab(tester);
    await tester.tap(find.byKey(const Key('edit-profile')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Household');
    await tester.ensureVisible(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(selected('Household (USD)'), findsOneWidget);
    await close(tester);
  });

  testWidgets('The selected profile opens again until it is deleted', (
    tester,
  ) async {
    await addOtherProfile(tester);
    await open(tester);
    expect(selected('Personal'), findsOneWidget);
    await tester.tap(find.byType(ProfileSelector));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other (EUR)').last);
    await settle(tester);
    await close(tester);

    await open(tester);
    expect(selected('Other'), findsOneWidget);
    await openSettingsTab(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('delete-profile')),
      200,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete-profile')));
    await tester.pumpAndSettle();
    expect(find.textContaining('schedules'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'DELETE');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-delete-profile')));
    await settle(tester);
    await close(tester);

    await open(tester);
    expect(selected('Personal'), findsOneWidget);
    await close(tester);
  });

  testWidgets('A newly created profile opens again', (tester) async {
    await open(tester);
    await openSettingsTab(tester);
    await tester.tap(find.byKey(const Key('create-profile')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Trip');
    await tester.ensureVisible(find.text('Create'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create'));
    await settle(tester);
    await close(tester);

    await open(tester);
    expect(selected('Trip'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Savings amounts have no sign', (tester) async {
    await tester.runAsync(() async {
      await save('Pay', TransactionType.income, 1000);
      await save('Food', TransactionType.expense, 200);
      await save('Fund', TransactionType.savings, 300);
    });
    await open(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-1')));
    await settle(tester);
    for (final (id, amount) in [
      ('Pay', r'+$10.00'),
      ('Food', r'-$2.00'),
      ('Fund', r'$3.00'),
    ]) {
      final label = find.byKey(ValueKey('transaction-amount-$id'));
      await tester.scrollUntilVisible(label, 200);
      expect(tester.widget<Text>(label).data, amount);
    }
    await close(tester);
  });

  testWidgets('Home Other opens the complete Stats breakdown', (tester) async {
    await tester.runAsync(() async {
      for (var index = 0; index < 7; index++) {
        final categoryId = 'overview-$index';
        await LocalCategoryRepository(db).save(
          'a',
          TransactionCategory(
            id: categoryId,
            name: 'Category $index',
            type: TransactionType.expense,
            iconKey: 'category',
            colorArgb: 0xFFA3D3A8,
            defaultBudgetBucket: 'needs',
          ),
        );
        await LocalTransactionRepository(db).save(
          FinancialTransaction(
            id: categoryId,
            profileId: 'a',
            categoryId: categoryId,
            amountMinor: 100 - index,
            type: TransactionType.expense,
            occurredAt: DateTime(today.year, today.month, 1),
          ),
        );
      }
    });
    await open(tester);
    await tester.scrollUntilVisible(find.text('Other'), 100);
    await tester.ensureVisible(find.text('Other'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<PieChart>(find.byType(PieChart)).data.sections,
      hasLength(5),
    );
    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byType(SpendingOverview), 100);
    expect(
      tester.widget<SpendingOverview>(find.byType(SpendingOverview)).compact,
      isFalse,
    );
    expect(
      tester.widget<PieChart>(find.byType(PieChart)).data.sections,
      hasLength(7),
    );
    expect(find.text('Other'), findsNothing);
    expect(find.text('Category 6'), findsOneWidget);
    await close(tester);
  });

  for (final brightness in Brightness.values) {
    for (final (size, scale) in [
      (const Size(320, 568), 2.0),
      (const Size(390, 844), 1.0),
      (const Size(1280, 900), 1.0),
    ]) {
      testWidgets(
        'Dashboard fits $brightness at $size with text scale $scale',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.runAsync(() async {
            await save('Paycheck', TransactionType.income, 9223372036854775807);
            await save(
              'Purchase',
              TransactionType.expense,
              9223372036854775807,
            );
          });
          await tester.pumpWidget(
            ProviderScope(
              overrides: [databaseProvider.overrideWithValue(db)],
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                theme: brightness == Brightness.dark
                    ? AppTheme.dark
                    : AppTheme.light,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: const DashboardPage(),
              ),
            ),
          );
          await settle(tester);
          await tester.scrollUntilVisible(
            find.byType(DashboardSummaryCard),
            200,
          );
          expect(find.byType(DashboardSummaryCard), findsOneWidget);
          expect(tester.takeException(), isNull);
          final semantic = Theme.of(
            tester.element(find.byType(DashboardSummaryCard)),
          ).extension<AppSemanticColors>()!;
          for (final (label, foreground, icon) in [
            ('Expenses', semantic.onExpenseContainer, Icons.call_made_rounded),
            ('Income', semantic.onIncomeContainer, Icons.call_received_rounded),
            ('Savings', semantic.onInfoContainer, Icons.savings_rounded),
          ]) {
            final card = find.byKey(ValueKey('summary-${label.toLowerCase()}'));
            final texts = tester.widgetList<Text>(
              find.descendant(of: card, matching: find.byType(Text)),
            );
            // Expenses also compares itself with income, and Savings adds
            // what is left.
            expect(texts, hasLength(label == 'Income' ? 2 : 3));
            for (final text in texts) {
              expect(text.style?.color, foreground);
            }
            expect(
              tester
                  .widget<Icon>(
                    find.descendant(of: card, matching: find.byIcon(icon)),
                  )
                  .color,
              foreground,
            );
          }
          for (final tab in [1, 2, 3, 0]) {
            await tester.tap(find.byKey(ValueKey('dashboard-tab-$tab')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            if (tab == 0 || tab == 2) {
              await tester.scrollUntilVisible(find.byType(PieChart), 200);
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
            }
            if (tab == 2) {
              await tester.scrollUntilVisible(find.byType(LineChart), 200);
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              await tester.scrollUntilVisible(
                find.byKey(const Key('monthly-summary')),
                200,
              );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
            }
            await tester.drag(
              find.byType(ListView).first,
              const Offset(0, -2000),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
          await close(tester);
        },
      );
    }
  }

  testWidgets('Stats shows category limits in Month view without a budget', (
    tester,
  ) async {
    final card = find.byKey(const Key('category-limits'));
    await tester.runAsync(() => save('Food', TransactionType.expense, 1500));
    await open(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-2')));
    await settle(tester);
    expect(card, findsNothing);

    await tester.runAsync(
      () => LocalCategoryRepository(db).save(
        'a',
        const TransactionCategory(
          id: 'groceries',
          name: 'Groceries',
          type: TransactionType.expense,
          iconKey: 'grocery',
          colorArgb: 0xFFA3D3A8,
          defaultBudgetBucket: 'needs',
          monthlyLimitMinor: 1000,
        ),
      ),
    );
    await settle(tester);
    await tester.scrollUntilVisible(card, 200);
    expect(
      find.descendant(of: card, matching: find.text(r'$5.00 over')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text(r'$15.00 of $10.00')),
      findsOneWidget,
    );

    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(transactionScopeProvider('a').notifier)
        .setDates(DateScope.year(today.year));
    await settle(tester);
    expect(card, findsNothing);
    await close(tester);
  });

  group('A new month', () {
    DateTime monthFromNow(int delta) {
      final now = clock.now();
      return DateTime(now.year, now.month + delta);
    }

    /// Moves the test's clock to the next month, then resumes the app.
    Future<void> resumeNextMonth(WidgetTester tester) async {
      final next = monthFromNow(1);
      await tester.pump(next.difference(clock.now()));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
    }

    Future<void> showTab(WidgetTester tester, int tab) async {
      await tester.tap(find.byKey(Key('dashboard-tab-$tab')));
      await settle(tester);
    }

    Finder header(DateTime month) => find.text(DateFormat.yMMM().format(month));

    testWidgets('moves views and new entries to it', (tester) async {
      await open(tester);
      final next = monthFromNow(1);
      await resumeNextMonth(tester);
      expect(header(next), findsOneWidget);
      await tester.tap(find.byKey(const Key('add-transaction')));
      await tester.pumpAndSettle();
      final date = tester
          .widget<TransactionDialog>(find.byType(TransactionDialog))
          .initialDate!;
      expect(DateUtils.isSameMonth(date, next), isTrue);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await showTab(tester, 1);
      expect(header(next), findsOneWidget);
      await close(tester);
    });

    testWidgets('moves Home while the app stays open', (tester) async {
      await open(tester);
      final next = monthFromNow(1);
      await tester.pump(next.difference(clock.now()));
      await settle(tester);
      expect(header(next), findsOneWidget);
      await close(tester);
    });

    testWidgets('keeps a browsed month while the app stays open', (
      tester,
    ) async {
      await open(tester);
      final browsed = monthFromNow(-1);
      await tester.tap(find.byTooltip('Previous month'));
      await settle(tester);
      await tester.pump(monthFromNow(1).difference(clock.now()));
      await settle(tester);
      expect(header(browsed), findsOneWidget);
      await close(tester);
    });

    testWidgets('keeps browsed months', (tester) async {
      await open(tester);
      final homeMonth = monthFromNow(-1);
      final listMonth = monthFromNow(-2);
      await tester.tap(find.byTooltip('Previous month'));
      await settle(tester);
      // Transactions opens on Home's month, so one more step differs from it.
      await showTab(tester, 1);
      await tester.tap(find.byTooltip('Previous month'));
      await settle(tester);
      await resumeNextMonth(tester);
      expect(header(listMonth), findsOneWidget);
      await showTab(tester, 0);
      expect(header(homeMonth), findsOneWidget);
      await close(tester);
    });
  });

  testWidgets('Home lists the later of two same-time entries first', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (final (id, second) in [('a-first', 0), ('b-second', 1)]) {
        await LocalTransactionRepository(
          db,
          now: () => DateTime.utc(2026, 1, 1, 0, 0, second),
        ).save(
          FinancialTransaction(
            id: id,
            profileId: 'a',
            notes: id,
            amountMinor: 100,
            type: TransactionType.expense,
            categoryId: 'groceries',
            occurredAt: DateTime(today.year, today.month),
          ),
        );
      }
    });
    await open(tester);
    await tester.scrollUntilVisible(find.text('a-first'), 200);

    expect(
      tester.getTopLeft(find.text('b-second')).dy,
      lessThan(tester.getTopLeft(find.text('a-first')).dy),
    );
    await close(tester);
  });

  testWidgets('A failed list query shows a retry instead of an empty list', (
    tester,
  ) async {
    await tester.runAsync(() => save('Lunch', TransactionType.expense, 100));
    final repository = FailingListRepository(db);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          transactionRepositoryProvider.overrideWithValue(repository),
        ],
        child: const ExpenseTrackerApp(),
      ),
    );
    await settle(tester);
    await tester.tap(find.byKey(const Key('dashboard-tab-1')));
    await settle(tester);
    const message = 'Could not load transactions. Try again.';
    expect(find.text(message), findsOneWidget);
    expect(find.byType(DashboardEmptyState), findsNothing);

    repository.failing = false;
    await tester.ensureVisible(find.text('Retry'));
    await tester.tap(find.text('Retry'));
    await settle(tester);
    expect(find.text(message), findsNothing);
    expect(find.text('Lunch'), findsOneWidget);
    await close(tester);
  });

  testWidgets('The unused money banner gives the reason', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          savingsRepositoryProvider.overrideWithValue(
            FailingSavingsRepository(),
          ),
        ],
        child: const ExpenseTrackerApp(),
      ),
    );
    await settle(tester);
    expect(
      find.textContaining(
        errorMessage(
          lookupAppLocalizations(const Locale('en')),
          const ProblemError(Problem.totalsOutOfRange),
        ),
      ),
      findsOneWidget,
    );
    await close(tester);
  });
}
