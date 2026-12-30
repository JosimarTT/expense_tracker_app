import 'dart:async';

import 'package:expense_tracker_app/app/theme/app_colors.dart';
import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/features/dashboard/domain/spending_analytics.dart';
import 'package:expense_tracker_app/features/dashboard/presentation/spending_charts.dart';
import 'package:expense_tracker_app/features/dashboard/presentation/stats_analytics_panel.dart';
import 'package:expense_tracker_app/features/dashboard/presentation/stats_providers.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/domain/transaction_filter.dart';
import 'package:expense_tracker_app/features/transactions/presentation/transaction_scope_provider.dart';
import 'package:expense_tracker_app/features/transactions/presentation/transaction_type_icon.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const profile = LocalProfile(
    id: 'a',
    name: 'Profile',
    currencyCode: 'USD',
    currencyScale: 2,
  );

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    for (final (size, scale) in [
      (const Size(320, 568), 2.0),
      (const Size(390, 844), 1.0),
      (const Size(1000, 900), 1.0),
    ]) {
      testWidgets('Filtered Stats fits ${theme.brightness} $size at $scale', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              statsTotalsProvider.overrideWith(
                (ref, key) => Stream.value(
                  TransactionTotals(
                    expense: BigInt.from(300),
                    expenseCount: 2,
                    expenseFromSavings: BigInt.from(100),
                  ),
                ),
              ),
              statsCategoriesProvider.overrideWith(
                (ref, key) => Stream.value({'food': BigInt.from(300)}),
              ),
              statsPeriodsProvider.overrideWith(
                (ref, key) => Stream.value([
                  for (var month = 1; month <= 2; month++)
                    PeriodTotal(
                      start: DateTime(2026, month),
                      end: DateTime(2026, month + 1),
                      totals: TransactionTotals(
                        expense: BigInt.from(month * 100),
                      ),
                    ),
                ]),
              ),
            ],
            child: MaterialApp(
              theme: theme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(
                body: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    StatsAnalyticsPanel(
                      profile: profile,
                      categories: const [],
                      formatAmount: (amount) => '\$$amount',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        final container = ProviderScope.containerOf(
          tester.element(find.byType(StatsAnalyticsPanel)),
        );
        container
            .read(transactionScopeProvider('a').notifier)
            .setDates(const DateScope.allTime());
        await tester.pumpAndSettle();
        expect(find.textContaining('vs previous month'), findsNothing);
        await tester.scrollUntilVisible(find.byType(SpendingTrendChart), 150);
        expect(find.text('Monthly trend'), findsOneWidget);
        final chart = tester.widget<LineChart>(find.byType(LineChart));
        expect(chart.data.lineBarsData.single.spots.map((spot) => spot.y), [
          0.5,
          1.0,
        ]);
        await tester.scrollUntilVisible(
          find.byKey(const Key('monthly-summary')),
          150,
        );
        expect(find.text('Period summary'), findsOneWidget);
        // The summary follows the trend: no card counts the expenses.
        expect(
          tester.getRect(find.byKey(const Key('monthly-summary'))).top,
          tester.getRect(find.byType(SpendingTrendChart)).bottom + 12,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      });
    }
  }

  testWidgets('The trend type is a local choice unless a type is filtered', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          statsTotalsProvider.overrideWith(
            (ref, key) => Stream.value(TransactionTotals()),
          ),
          statsCategoriesProvider.overrideWith((ref, key) => Stream.value({})),
          statsPeriodsProvider.overrideWith(
            (ref, key) => Stream.value([
              PeriodTotal(
                start: DateTime(2026, 10),
                end: DateTime(2026, 11),
                totals: TransactionTotals(
                  expense: BigInt.from(100),
                  income: BigInt.from(200),
                  savings: BigInt.from(300),
                ),
              ),
            ]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: ListView(
              children: [
                StatsAnalyticsPanel(
                  profile: profile,
                  categories: const [],
                  formatAmount: (amount) => '\$$amount',
                ),
                const SizedBox(height: 3000),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(StatsAnalyticsPanel)),
    );
    final income = find.widgetWithText(ChoiceChip, 'Income');
    await tester.scrollUntilVisible(income, 150);
    // Expense is the start, not All.
    expect(find.text(r'Highest daily spending: $100'), findsOneWidget);
    await tester.ensureVisible(income);
    await tester.pumpAndSettle();
    await tester.tap(income);
    await tester.pumpAndSettle();
    expect(find.text(r'Highest daily income: $200'), findsOneWidget);
    expect(container.read(transactionScopeProvider('a')).filter.type, isNull);

    // The list drops the panel once it is far out of view.
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(find.byType(StatsAnalyticsPanel), findsNothing);
    position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byType(SpendingTrendChart), 150);
    expect(find.text(r'Highest daily income: $200'), findsOneWidget);

    container
        .read(transactionScopeProvider('a').notifier)
        .setType(TransactionType.savings);
    await tester.pumpAndSettle();
    expect(find.text(r'Highest daily savings: $300'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);

    container.read(transactionScopeProvider('a').notifier).setType(null);
    await tester.pumpAndSettle();
    expect(find.text(r'Highest daily income: $200'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNWidgets(4));

    final all = find.widgetWithText(ChoiceChip, 'All');
    await tester.ensureVisible(all);
    await tester.pumpAndSettle();
    await tester.tap(all);
    await tester.pumpAndSettle();
    LineChartData chart() =>
        tester.widget<LineChart>(find.byType(LineChart)).data;
    expect(find.text('Highest daily amounts'), findsOneWidget);
    expect(chart().lineBarsData, hasLength(3));

    // A shared type filter still replaces All and hides the pills.
    container
        .read(transactionScopeProvider('a').notifier)
        .setType(TransactionType.savings);
    await tester.pumpAndSettle();
    expect(find.text(r'Highest daily savings: $300'), findsOneWidget);
    expect(chart().lineBarsData, hasLength(1));
    expect(find.byType(ChoiceChip), findsNothing);
  });

  testWidgets('All time shows no error while the date range is unknown', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          statsTotalsProvider.overrideWith((ref, key) => const Stream.empty()),
          statsCategoriesProvider.overrideWith((ref, key) => Stream.value({})),
          statsPeriodsProvider.overrideWith(
            (ref, key) => key.granularity == PeriodGranularity.year
                ? Stream.value([])
                : Stream.error(ArgumentError('Too many periods')),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: StatsAnalyticsPanel(
              profile: profile,
              categories: const [],
              formatAmount: (amount) => '\$$amount',
            ),
          ),
        ),
      ),
    );
    ProviderScope.containerOf(tester.element(find.byType(StatsAnalyticsPanel)))
        .read(transactionScopeProvider('a').notifier)
        .setDates(const DateScope.allTime());
    await tester.pump();
    await tester.pump();
    expect(find.text('Could not load statistics. Try again.'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('Oversized period totals explain the missing summary', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          statsTotalsProvider.overrideWith(
            (ref, key) => Stream.value(
              TransactionTotals(
                income: BigInt.parse('9223372036854775808'),
                incomeCount: 2,
              ),
            ),
          ),
          statsCategoriesProvider.overrideWith((ref, key) => Stream.value({})),
          statsPeriodsProvider.overrideWith((ref, key) => Stream.value([])),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: StatsAnalyticsPanel(
                profile: profile,
                categories: const [],
                formatAmount: (amount) => '\$$amount',
              ),
            ),
          ),
        ),
      ),
    );
    ProviderScope.containerOf(tester.element(find.byType(StatsAnalyticsPanel)))
        .read(transactionScopeProvider('a').notifier)
        .setDates(const DateScope.allTime());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('monthly-summary')), findsNothing);
    expect(
      find.textContaining('Period totals exceed the supported range'),
      findsOneWidget,
    );
  });

  testWidgets('Remaining to allocate needs totals without filters', (
    tester,
  ) async {
    var loading = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          statsTotalsProvider.overrideWith(
            (ref, key) => loading && key.filter.matchesAllEntries
                ? const Stream.empty()
                : Stream.value(TransactionTotals(expense: BigInt.from(100))),
          ),
          statsCategoriesProvider.overrideWith((ref, key) => Stream.value({})),
          statsPeriodsProvider.overrideWith((ref, key) => Stream.value([])),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: StatsAnalyticsPanel(
                profile: profile,
                categories: const [],
                formatAmount: (amount) => '\$$amount',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(StatsAnalyticsPanel)),
    ).read(transactionScopeProvider('a').notifier);
    final amount = find.byKey(const Key('remaining-amount'));
    final note = find.textContaining('to see what remains to allocate');

    scope.setDates(const DateScope.allTime());
    await tester.pumpAndSettle();
    expect(amount, findsOneWidget);
    expect(note, findsNothing);

    for (final (apply, clear) in [
      (() => scope.setType(TransactionType.expense), () => scope.setType(null)),
      (
        () => scope.setCategories({'food'}),
        () => scope.setCategories(const []),
      ),
      (() => scope.setQuery('lunch'), () => scope.setQuery('')),
    ]) {
      apply();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('monthly-summary')), findsOneWidget);
      expect(amount, findsNothing);
      expect(note, findsOneWidget);
      clear();
      await tester.pumpAndSettle();
      expect(amount, findsOneWidget);
      expect(note, findsNothing);
    }

    // The old filtered totals stay on screen while the new ones load.
    scope.setQuery('lunch');
    await tester.pumpAndSettle();
    loading = true;
    scope.setDates(DateScope.month(DateTime(2026, 3)));
    scope.setQuery('');
    await tester.pump();
    await tester.pump();
    expect(amount, findsNothing);
    expect(note, findsOneWidget);
  });

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets('The remainder is tinted by its sign, ${theme.brightness}', (
      tester,
    ) async {
      final totals = StreamController<TransactionTotals>.broadcast();
      addTearDown(totals.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            statsTotalsProvider.overrideWith((ref, key) => totals.stream),
            statsCategoriesProvider.overrideWith(
              (ref, key) => Stream.value({}),
            ),
            statsPeriodsProvider.overrideWith((ref, key) => Stream.value([])),
          ],
          child: MaterialApp(
            theme: theme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: StatsAnalyticsPanel(
                  profile: profile,
                  categories: const [],
                  formatAmount: (amount) => '\$$amount',
                ),
              ),
            ),
          ),
        ),
      );
      ProviderScope.containerOf(
            tester.element(find.byType(StatsAnalyticsPanel)),
          )
          .read(transactionScopeProvider('a').notifier)
          .setDates(const DateScope.allTime());
      await tester.pump();
      final semantic = theme.extension<AppSemanticColors>()!;
      final amount = find.byKey(const Key('remaining-amount'));

      for (final (income, fromSavings, container, foreground) in [
        (150, 0, semantic.incomeContainer, semantic.onIncomeContainer),
        (100, 0, semantic.incomeContainer, semantic.onIncomeContainer),
        (50, 20, semantic.expenseContainer, semantic.onExpenseContainer),
      ]) {
        totals.add(
          TransactionTotals(
            income: BigInt.from(income),
            expense: BigInt.from(100 + fromSavings),
            expenseFromSavings: BigInt.from(fromSavings),
          ),
        );
        await tester.pumpAndSettle();
        final card = find.ancestor(of: amount, matching: find.byType(Card));
        expect(tester.widget<Card>(card).color, container);
        expect(tester.widget<Text>(amount).style!.color, foreground);
        expect(
          find.text('Paid from savings'),
          fromSavings > 0 ? findsOneWidget : findsNothing,
        );
      }

      final expenses = find.descendant(
        of: find.byKey(const Key('monthly-summary')),
        matching: find.text('Expenses'),
      );
      final icon = find.descendant(
        of: find.ancestor(of: expenses, matching: find.byType(Wrap)),
        matching: find.byType(TransactionTypeIcon),
      );
      expect(
        tester.getRect(find.text('Paid from savings')).left,
        greaterThan(tester.getRect(icon).right),
      );
      expect(
        tester.getRect(find.text('Paid from savings')).left,
        tester.getRect(expenses).left,
      );
    });
  }

  testWidgets('A yearly trend labels its points with years', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SpendingTrendChart(
            formatAmount: (amount) => '\$$amount',
            analytics: SpendingAnalytics.aggregated(
              month: DateTime(2026),
              totals: TransactionTotals(expense: BigInt.from(300)),
              categories: const {},
              periods: [
                for (final (year, amount) in [(1925, 100), (1926, 200)])
                  PeriodTotal(
                    start: DateTime(year),
                    end: DateTime(year + 1),
                    totals: TransactionTotals(expense: BigInt.from(amount)),
                  ),
              ],
              granularity: PeriodGranularity.year,
              periodLabel: 'All time',
              comparePreviousMonth: false,
            ),
          ),
        ),
      ),
    );
    expect(find.text('Yearly trend'), findsOneWidget);
    expect(find.text('1925'), findsOneWidget);
    expect(find.text('1926'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'1925: \$100\. 1926: \$200')),
      findsOneWidget,
    );
  });

  testWidgets('Stats failures are explicit and retryable', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          statsTotalsProvider.overrideWith(
            (ref, key) => Stream.error(StateError('Database unavailable')),
          ),
          statsCategoriesProvider.overrideWith((ref, key) => Stream.value({})),
          statsPeriodsProvider.overrideWith((ref, key) => Stream.value([])),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: StatsAnalyticsPanel(
              profile: profile,
              categories: const [],
              formatAmount: (amount) => '\$$amount',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Could not load statistics. Try again.'), findsOneWidget);
    expect(find.text('Retry statistics'), findsOneWidget);
    expect(find.byType(ExpenseStatsCard), findsNothing);
    await tester.tap(find.text('Retry statistics'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load statistics. Try again.'), findsOneWidget);
  });

  for (final (days, expected) in [
    (1, PeriodGranularity.day),
    (100, PeriodGranularity.week),
    (400, PeriodGranularity.month),
    (4000, PeriodGranularity.year),
  ]) {
    testWidgets('All time chooses $expected for $days days of matches', (
      tester,
    ) async {
      final first = DateTime(2026, 1, 1);
      final last = DateTime(2026, 1, days);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            statsTotalsProvider.overrideWith(
              (ref, key) => Stream.value(
                TransactionTotals(
                  expense: BigInt.from(100),
                  expenseCount: 1,
                  firstOccurredAt: first.toUtc(),
                  lastOccurredAt: last.toUtc(),
                ),
              ),
            ),
            statsCategoriesProvider.overrideWith(
              (ref, key) => Stream.value({'food': BigInt.from(100)}),
            ),
            statsPeriodsProvider.overrideWith(
              (ref, key) => Stream.value([
                PeriodTotal(
                  start: key.granularity.floor(first),
                  end: key.granularity.next(key.granularity.floor(first)),
                  totals: TransactionTotals(expense: BigInt.from(100)),
                ),
              ]),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                child: StatsAnalyticsPanel(
                  profile: profile,
                  categories: const [],
                  formatAmount: (amount) => '\$$amount',
                ),
              ),
            ),
          ),
        ),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(StatsAnalyticsPanel)),
      );
      container
          .read(transactionScopeProvider('a').notifier)
          .setDates(const DateScope.allTime());
      await tester.pumpAndSettle();
      final chart = tester.widget<SpendingTrendChart>(
        find.byType(SpendingTrendChart),
      );
      expect(chart.analytics.granularity, expected);
      expect(chart.analytics.comparePreviousMonth, isFalse);
      expect(tester.takeException(), isNull);
    });
  }
}
