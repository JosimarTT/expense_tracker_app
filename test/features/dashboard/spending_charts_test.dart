import 'package:expense_tracker_app/app/theme/app_colors.dart';
import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/features/dashboard/domain/spending_analytics.dart';
import 'package:expense_tracker_app/features/dashboard/presentation/spending_charts.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/presentation/transaction_type_label.dart';
import 'package:expense_tracker_app/features/transactions/domain/transaction_filter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_tracker_app/features/profiles/domain/category.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('Nunito')
      ..addFont(rootBundle.load('assets/fonts/Nunito-Variable.ttf'));
    await loader.load();
  });
  const longName = 'Entertainment and subscriptions for the entire household';
  for (final theme in [AppTheme.light, AppTheme.dark]) {
    for (final (width, scale, unit) in [
      (320.0, 1.0, 1),
      (390.0, 1.0, 1),
      (760.0, 1.0, 1),
      (320.0, 2.0, 1),
      (320.0, 2.0, 1000),
    ]) {
      final stacked = unit > 1;
      testWidgets('Legend at $width / $scale / $unit / ${theme.brightness}', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final semantics = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              theme: theme,
              home: Scaffold(
                body: MediaQuery(
                  data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SpendingOverview(
                      compact: true,
                      analytics: SpendingAnalytics(
                        profileId: 'a',
                        month: DateTime(2026, 10),
                        transactions: [
                          for (final (id, amount) in [
                            ('long', 200),
                            ('short', 100),
                          ])
                            FinancialTransaction(
                              id: id,
                              profileId: 'a',
                              categoryId: id,
                              amountMinor: amount * unit,
                              type: TransactionType.expense,
                              occurredAt: DateTime(2026, 10, 1),
                            ),
                        ],
                      ),
                      categories: [
                        for (final (id, name) in [
                          ('long', longName),
                          ('short', 'Food'),
                        ])
                          TransactionCategory(
                            id: id,
                            name: name,
                            type: TransactionType.expense,
                            iconKey: 'category',
                            colorArgb: 0xFF000000,
                            defaultBudgetBucket: null,
                          ),
                      ],
                      formatAmount: (amount) =>
                          '\$${(amount.toInt() / 100).toStringAsFixed(2)}',
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final category = find.byKey(const ValueKey('legend-category-long'));
          final amount = find.byKey(const ValueKey('legend-amount-long'));
          final percentage = find.byKey(
            const ValueKey('legend-percentage-long'),
          );
          final categoryText = tester.widget<Text>(category);
          // At 2x text a word of the long name is wider than a 320px column.
          expect(categoryText.maxLines, scale == 2 ? 1 : 2);
          expect(categoryText.overflow, TextOverflow.ellipsis);
          expect(categoryText.textAlign, TextAlign.left);
          expect(find.text('67%'), findsOneWidget);
          expect(find.text('33%'), findsOneWidget);
          // The donut's center stays empty.
          expect(find.text('Total'), findsNothing);
          expect(find.textContaining('Total expenses'), findsNothing);
          if (stacked) {
            expect(find.byType(Table), findsNothing);
            expect(
              tester.getRect(amount).top,
              greaterThanOrEqualTo(tester.getRect(category).bottom),
            );
            // One line: no break inside the number.
            expect(
              tester.getSize(amount).height,
              tester.getSize(percentage).height,
            );
          } else {
            expect(tester.widget<Text>(amount).textAlign, TextAlign.right);
            expect(tester.widget<Text>(percentage).textAlign, TextAlign.right);
            expect(
              tester.getRect(amount).right,
              closeTo(
                tester
                    .getRect(find.byKey(const ValueKey('legend-amount-short')))
                    .right,
                0.1,
              ),
            );
            expect(
              tester.getRect(percentage).right,
              closeTo(
                tester
                    .getRect(
                      find.byKey(const ValueKey('legend-percentage-short')),
                    )
                    .right,
                0.1,
              ),
            );
          }
          expect(find.bySemanticsLabel(RegExp(longName)), findsWidgets);
          final legend = tester.getRect(category);
          final pie = tester.getRect(find.byType(PieChart));
          if (scale == 1 && width >= 390) {
            expect(legend.left, greaterThan(pie.right));
          } else {
            expect(legend.top, greaterThan(pie.bottom));
          }
          await tester.tap(category);
          await tester.pumpAndSettle();
          expect(find.text(longName), findsNWidgets(2));
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        } finally {
          semantics.dispose();
        }
      });
    }
  }
  for (final count in [0, 1, 5, 6, 10]) {
    testWidgets(
      'Compact overview groups $count categories without losing money',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var opened = false;
        final analytics = SpendingAnalytics(
          profileId: 'a',
          month: DateTime(2026, 10),
          transactions: [
            for (var index = 0; index < count; index++)
              FinancialTransaction(
                id: '$index',
                profileId: 'a',
                categoryId: 'Category $index',
                amountMinor: 100 - index,
                type: TransactionType.expense,
                occurredAt: DateTime(2026, 10, 1),
              ),
          ],
        );
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            theme: AppTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                child: SpendingOverview(
                  compact: true,
                  onShowAll: () => opened = true,
                  analytics: analytics,
                  categories: const [],
                  formatAmount: (amount) => '\$$amount',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (count == 0) {
          expect(find.byType(PieChart), findsNothing);
          expect(find.textContaining('Total expenses'), findsNothing);
          expect(find.textContaining('No expenses this month'), findsOneWidget);
          return;
        }
        final pie = tester.widget<PieChart>(find.byType(PieChart));
        expect(pie.data.sections.length, count > 5 ? 5 : count);
        expect(
          pie.data.sections.fold(0.0, (sum, section) => sum + section.value),
          closeTo(100, 0.00001),
        );
        expect(
          tester.getRect(find.byType(Table)).left,
          greaterThan(tester.getRect(find.byType(PieChart)).right),
        );
        expect(
          tester.getSize(find.byKey(const Key('spending-overview'))).height,
          lessThanOrEqualTo(300),
        );
        expect(find.text('October 2026'), findsNothing);
        expect(find.textContaining('Total expenses:'), findsNothing);
        // With one category its legend row is the only place with the total.
        expect(
          find.text('\$${analytics.expenseMinor}'),
          count == 1 ? findsOneWidget : findsNothing,
        );
        if (count > 5) {
          final other = analytics.categoryMinor.entries
              .skip(4)
              .fold(BigInt.zero, (sum, entry) => sum + entry.value);
          expect(find.text('Other'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('legend-category-Category 4')),
            findsNothing,
          );
          expect(
            tester
                .widget<Text>(find.byKey(const ValueKey('legend-amount-null')))
                .data,
            '\$$other',
          );
          expect(
            pie.data.sections.last.value,
            closeTo(other / analytics.expenseMinor * 100, 0.00001),
          );
          if (count == 10) {
            expect(
              pie.data.sections.last.value,
              greaterThan(pie.data.sections.first.value),
            );
          }
          await tester.tap(find.text('Other'));
          await tester.pumpAndSettle();
          expect(opened, isTrue);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        } else {
          expect(find.text('Other'), findsNothing);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Legend wraps names between words and never shows 0%', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const names = {
      'home': 'Housing',
      'other': 'Other expense',
      'word': 'Telecommunications',
    };
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        theme: AppTheme.light,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: SpendingOverview(
              compact: true,
              analytics: SpendingAnalytics(
                profileId: 'a',
                month: DateTime(2026, 10),
                transactions: [
                  for (final (id, amount) in [
                    ('home', 10150000),
                    ('other', 30000),
                    ('word', 20000),
                  ])
                    FinancialTransaction(
                      id: id,
                      profileId: 'a',
                      categoryId: id,
                      amountMinor: amount,
                      type: TransactionType.expense,
                      occurredAt: DateTime(2026, 10, 1),
                    ),
                ],
              ),
              categories: [
                for (final MapEntry(:key, :value) in names.entries)
                  TransactionCategory(
                    id: key,
                    name: value,
                    type: TransactionType.expense,
                    iconKey: 'category',
                    colorArgb: 0xFF000000,
                    defaultBudgetBucket: null,
                  ),
              ],
              formatAmount: (amount) =>
                  '\$${(amount.toInt() / 100).toStringAsFixed(2)}',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    RenderParagraph paragraph(String text) => tester.renderObject(
      find.descendant(of: find.text(text), matching: find.byType(RichText)),
    );
    expect(find.text('<1%'), findsNWidgets(2));
    expect(find.text('0%'), findsNothing);
    final oneLine = tester.getSize(find.text('Housing')).height;
    expect(
      tester.getSize(find.text('Other expense')).height,
      greaterThan(oneLine),
    );
    expect(paragraph('Other expense').didExceedMaxLines, isFalse);
    expect(tester.getSize(find.text('Telecommunications')).height, oneLine);
    expect(paragraph('Telecommunications').didExceedMaxLines, isTrue);
    expect(
      tester.getRect(find.text('Other expense')).left,
      greaterThan(tester.getRect(find.byType(PieChart)).right),
    );
    expect(tester.takeException(), isNull);
  });

  for (final (granularity, count, labels) in [
    (PeriodGranularity.day, 31, ['1', '8', '15', '22', '29']),
    (PeriodGranularity.day, 29, ['1', '8', '15', '22', '29']),
    (PeriodGranularity.day, 7, ['1', '2', '3', '4', '5', '6', '7']),
    (
      PeriodGranularity.month,
      12,
      ['Jan 2026', 'Apr 2026', 'Jul 2026', 'Oct 2026'],
    ),
  ]) {
    testWidgets('Trend labels $count ${granularity.name} periods evenly', (
      tester,
    ) async {
      DateTime start(int index) => granularity == PeriodGranularity.month
          ? DateTime(2026, index + 1)
          : DateTime(2026, 1, index + 1);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          theme: AppTheme.light,
          home: Scaffold(
            body: SpendingTrendChart(
              today: DateTime(2027),
              analytics: SpendingAnalytics.aggregated(
                month: DateTime(2026),
                totals: TransactionTotals(expense: BigInt.from(count)),
                categories: const {},
                periods: [
                  for (var index = 0; index < count; index++)
                    PeriodTotal(
                      start: start(index),
                      end: start(index + 1),
                      totals: TransactionTotals(expense: BigInt.one),
                    ),
                ],
                granularity: granularity,
                periodLabel: 'Range',
                comparePreviousMonth: false,
              ),
              formatAmount: (amount) => '\$$amount',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final shown = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(LineChart),
              matching: find.byType(Text),
            ),
          )
          .map((text) => text.data)
          .where((data) => data!.isNotEmpty);
      expect(shown, labels);
      final data = tester.widget<LineChart>(find.byType(LineChart)).data;
      expect(data.lineTouchData.touchTooltipData.fitInsideHorizontally, isTrue);
      expect(data.clipData.any, isFalse);
    });
  }

  for (final (type, noun, record) in [
    (TransactionType.expense, 'expenses', 'an expense'),
    (TransactionType.income, 'income', 'income'),
    (TransactionType.savings, 'savings', 'savings'),
  ]) {
    testWidgets('The ${type.name} trend shows its own amounts and colors', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final semantic = AppTheme.light.extension<AppSemanticColors>()!;
      final (line, fill) = switch (type) {
        TransactionType.expense => (
          semantic.expense,
          semantic.expenseContainer,
        ),
        TransactionType.income => (semantic.income, semantic.incomeContainer),
        TransactionType.savings => (semantic.info, semantic.infoContainer),
      };
      // Each type peaks in a different month.
      TransactionTotals totals(int month) => TransactionTotals(
        expense: BigInt.from([400, 100, 0][month - 1]),
        income: BigInt.from([100, 400, 0][month - 1]),
        savings: BigInt.from([0, 100, 400][month - 1]),
      );
      TransactionType? tapped;
      Future<void> pump(List<PeriodTotal> periods) => tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          theme: AppTheme.light,
          home: Scaffold(
            body: SpendingTrendChart(
              type: type,
              today: DateTime(2027),
              onTypeSelected: (value) => tapped = value,
              formatAmount: (amount) => '\$$amount',
              analytics: SpendingAnalytics.aggregated(
                month: DateTime(2026),
                totals: TransactionTotals(),
                categories: const {},
                periods: periods,
                granularity: PeriodGranularity.month,
                periodLabel: 'Range',
                comparePreviousMonth: false,
              ),
            ),
          ),
        ),
      );
      await pump([
        for (var month = 1; month <= 3; month++)
          PeriodTotal(
            start: DateTime(2026, month),
            end: DateTime(2026, month + 1),
            totals: totals(month),
          ),
      ]);
      final bar = tester
          .widget<LineChart>(find.byType(LineChart))
          .data
          .lineBarsData
          .single;
      expect(bar.spots.map((spot) => spot.y), switch (type) {
        TransactionType.expense => [0.8, 1.0, 1.0],
        TransactionType.income => [0.2, 1.0, 1.0],
        TransactionType.savings => [0.0, 0.2, 1.0],
      });
      expect(bar.color, line);
      expect(bar.belowBarData.color, fill);
      expect(find.text('Monthly trend'), findsOneWidget);
      // The header and the first card already give the period.
      expect(find.textContaining('Range'), findsNothing);
      expect(find.text('Running total'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          RegExp(
            '^${type.label(lookupAppLocalizations(const Locale('en')))}\n\\\$500\$',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('Monthly $noun\\. .*\\\$400')),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(ChoiceChip, 'Income'));
      expect(tapped, TransactionType.income);

      await pump(const []);
      expect(
        find.text('Record $record to see your monthly trend.'),
        findsOneWidget,
      );
      expect(find.byType(ChoiceChip), findsNWidgets(4));
      semantics.dispose();
    });
  }

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    for (final (size, scale) in [
      (const Size(320, 900), 2.0),
      (const Size(390, 844), 1.0),
    ]) {
      testWidgets(
        'The All trend shares one scale, ${theme.brightness} $size at $scale',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final semantics = tester.ensureSemantics();
          final semantic = theme.extension<AppSemanticColors>()!;
          Future<void> pump(List<PeriodTotal> periods) => tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              theme: theme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: SpendingTrendChart(
                    type: null,
                    today: DateTime(2027),
                    onTypeSelected: (_) {},
                    formatAmount: (amount) => '\$$amount',
                    analytics: SpendingAnalytics.aggregated(
                      month: DateTime(2026),
                      totals: TransactionTotals(),
                      categories: const {},
                      periods: periods,
                      granularity: PeriodGranularity.month,
                      periodLabel: 'Range',
                      comparePreviousMonth: false,
                    ),
                  ),
                ),
              ),
            ),
          );
          await pump([
            for (final (month, expense, income, savings) in [
              (1, 200, 400, 0),
              (2, 100, 0, 40),
              (3, 0, 0, 0),
            ])
              PeriodTotal(
                start: DateTime(2026, month),
                end: DateTime(2026, month + 1),
                totals: TransactionTotals(
                  expense: BigInt.from(expense),
                  income: BigInt.from(income),
                  savings: BigInt.from(savings),
                ),
              ),
          ]);

          final data = tester.widget<LineChart>(find.byType(LineChart)).data;
          final lines = data.lineBarsData;
          expect(
            [
              for (final line in lines) [for (final spot in line.spots) spot.y],
            ],
            [
              [0.5, 0.75, 0.75],
              [1.0, 1.0, 1.0],
              [0.0, 0.1, 0.1],
            ],
          );
          expect(
            [for (final line in lines) line.color],
            [semantic.expense, semantic.income, semantic.info],
          );
          // Dashes tell the lines apart without color; a fill would hide them.
          expect({for (final line in lines) '${line.dashArray}'}, hasLength(3));
          expect(lines.any((line) => line.belowBarData.show), isFalse);

          expect(find.text('Running total'), findsOneWidget);
          expect(data.extraLinesData.horizontalLines, hasLength(3));
          for (final label in [
            r'Expense\n\$300',
            r'Income\n\$400',
            r'Savings\n\$40',
          ]) {
            expect(find.bySemanticsLabel(RegExp('^$label\$')), findsOneWidget);
          }
          expect(
            find.bySemanticsLabel(
              RegExp(
                r'^Monthly expenses, income and savings\. '
                r'Jan 1, 2026: Expense \$200, Income \$400\. '
                r'Feb 1, 2026: Expense \$100, Savings \$40$',
              ),
            ),
            findsOneWidget,
          );
          expect(
            tester
                .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'All'))
                .selected,
            isTrue,
          );

          // The chart passes the touched spots from the highest down.
          final items = data.lineTouchData.touchTooltipData.getTooltipItems([
            for (final index in [1, 0, 2])
              LineBarSpot(lines[index], index, lines[index].spots[1]),
          ]);
          expect(
            [for (final item in items) item?.text],
            [
              'Feb 1, 2026\n'
                  'Expense \$300 (+\$100)\n'
                  'Income \$400 (+\$0)\n'
                  'Savings \$40 (+\$40)',
              null,
              null,
            ],
          );
          // Above the chart it would cover the legend.
          expect(
            data.lineTouchData.touchTooltipData.fitInsideVertically,
            isTrue,
          );
          final touch = await tester.startGesture(
            tester.getCenter(find.byType(LineChart)),
          );
          await tester.pump(const Duration(seconds: 1));
          expect(tester.takeException(), isNull);
          await touch.up();
          await tester.pumpAndSettle();

          await pump(const []);
          expect(
            find.text('Record a transaction to see your monthly trend.'),
            findsOneWidget,
          );
          expect(find.byType(LineChart), findsNothing);
          semantics.dispose();
        },
      );
    }
  }

  for (final (name, today, amounts, points) in [
    ('stops today', DateTime(2026, 10, 3), [100, 0, 0, 0, 0], 3),
    ('reaches a future entry', DateTime(2026, 10, 2), [100, 0, 0, 50, 0], 4),
    ('ends with the period', DateTime(2026, 11), [100, 0, 0, 0, 0], 5),
    ('is a dot on the first day', DateTime(2026, 10), [100, 0, 0, 0, 0], 1),
  ]) {
    testWidgets('The trend line $name', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          theme: AppTheme.light,
          home: Scaffold(
            body: SpendingTrendChart(
              today: today,
              formatAmount: (amount) => '\$$amount',
              analytics: SpendingAnalytics.aggregated(
                month: DateTime(2026, 10),
                totals: TransactionTotals(),
                categories: const {},
                periods: [
                  for (var index = 0; index < amounts.length; index++)
                    PeriodTotal(
                      start: DateTime(2026, 10, index + 1),
                      end: DateTime(2026, 10, index + 2),
                      totals: TransactionTotals(
                        expense: BigInt.from(amounts[index]),
                      ),
                    ),
                ],
                granularity: PeriodGranularity.day,
                periodLabel: null,
                comparePreviousMonth: false,
              ),
            ),
          ),
        ),
      );
      final data = tester.widget<LineChart>(find.byType(LineChart)).data;
      final line = data.lineBarsData.single;
      expect(line.spots, hasLength(points));
      expect(line.dotData.show, points == 1);
      // The axis still covers the whole period.
      expect(data.maxX, 5);
    });
  }

  for (final (previous, expense, text) in [
    (1000, 31770, '31x the previous month.'),
    (1000, 10000, '10x the previous month.'),
    (1000, 9999, 'Up 899% vs previous month.'),
    (1000, 1255, 'Up 25% vs previous month.'),
    (1000, 1001, 'Up <1% vs previous month.'),
    (1000, 1000, 'Unchanged vs previous month.'),
    (1000, 999, 'Down <1% vs previous month.'),
    (1000, 1, 'Down 99% vs previous month.'),
    (1000, 0, 'Down 100% vs previous month.'),
    (0, 1000, 'No expenses recorded in the previous month to compare.'),
  ]) {
    testWidgets('Expenses of $expense after $previous say "$text"', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          theme: AppTheme.light,
          home: Scaffold(
            body: ExpenseStatsCard(
              analytics: SpendingAnalytics.aggregated(
                month: DateTime(2026, 10),
                totals: TransactionTotals(expense: BigInt.from(expense)),
                categories: const {},
                periods: const [],
                granularity: PeriodGranularity.day,
                periodLabel: null,
                comparePreviousMonth: true,
                previousExpense: BigInt.from(previous),
              ),
              formatAmount: (amount) => '\$$amount',
            ),
          ),
        ),
      );
      expect(find.text(text), findsOneWidget);
    });
  }

  testWidgets('The total card shows the llama saving', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        theme: AppTheme.light,
        home: Scaffold(
          body: ExpenseStatsCard(
            analytics: SpendingAnalytics.aggregated(
              month: DateTime(2026, 10),
              totals: TransactionTotals(expense: BigInt.one),
              categories: const {},
              periods: const [],
              granularity: PeriodGranularity.day,
              periodLabel: null,
              comparePreviousMonth: false,
              previousExpense: BigInt.zero,
            ),
            formatAmount: (amount) => '\$$amount',
          ),
        ),
      ),
    );
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/mascot/llamita_saving.webp',
    );
    expect(tester.getSize(find.byType(Image)), const Size(96, 96));
  });

  testWidgets('Detailed overview retains all categories', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: SpendingOverview(
              analytics: SpendingAnalytics(
                profileId: 'a',
                month: DateTime(2026, 10),
                transactions: [
                  for (var index = 0; index < 7; index++)
                    FinancialTransaction(
                      id: '$index',
                      profileId: 'a',
                      categoryId: 'Category $index',
                      amountMinor: 100,
                      type: TransactionType.expense,
                      occurredAt: DateTime(2026, 10, 1),
                    ),
                ],
              ),
              categories: const [],
              formatAmount: (amount) => '\$$amount',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<PieChart>(find.byType(PieChart)).data.sections,
      hasLength(7),
    );
    expect(find.text('Other'), findsNothing);
    expect(find.text('Category 6'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
