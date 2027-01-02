import 'package:expense_tracker_app/app/theme/app_colors.dart';
import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/features/budgets/domain/budget_calculator.dart';
import 'package:expense_tracker_app/features/budgets/domain/budget_rule.dart';
import 'package:expense_tracker_app/features/dashboard/presentation/monthly_budget_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> show(
    WidgetTester tester, {
    required int saved,
    int? target,
    int income = 1000,
    String Function(int)? formatAmount,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      theme: AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: SingleChildScrollView(
            child: SavingsProgressRow(
              savedMinor: saved,
              progress: target == null
                  ? null
                  : BucketProgress(
                      bucket: BudgetBucket(
                        id: 'savings',
                        name: 'Savings',
                        allocationBps: 2000,
                      ),
                      targetMinor: target,
                      spentMinor: saved,
                    ),
              incomeMinor: income,
              formatAmount: formatAmount ?? (value) => '\$$value',
            ),
          ),
        ),
      ),
    ),
  );

  LinearProgressIndicator bar(WidgetTester tester) =>
      tester.widget(find.byType(LinearProgressIndicator));

  testWidgets('Shows saved, target and status on one line', (tester) async {
    await show(tester, saved: 50, target: 200);
    expect(find.text('Savings · 20%'), findsOneWidget);
    expect(find.text(r'$50 of $200'), findsOneWidget);
    final status = find.text(r'$150 to go');
    expect(
      tester.getTopRight(status).dx,
      tester.getTopRight(find.byType(LinearProgressIndicator)).dx,
    );
    expect(
      tester.getTopLeft(status).dy,
      tester.getTopLeft(find.text('Savings · 20%')).dy,
    );
    expect(bar(tester).value, 0.25);
    expect(bar(tester).color, AppSemanticColors.light.onInfoContainer);
    expect(bar(tester).semanticsLabel, 'Savings progress');
    expect(find.byType(Card), findsNothing);

    await show(tester, saved: 200, target: 200);
    expect(find.text('Reached'), findsOneWidget);
    expect(bar(tester).value, 1);

    await show(tester, saved: 260, target: 200);
    expect(find.text(r'$60 extra'), findsOneWidget);
    expect(find.text(r'$260 of $200'), findsOneWidget);
    expect(bar(tester).value, 1);
  });

  testWidgets('Zero and missing targets explain themselves without a bar', (
    tester,
  ) async {
    for (final (target, income, line) in [
      (0, 0, r'$30 saved · Record income to get a target'),
      (0, 1000, r'$30 saved · The target is zero for this month'),
      (null, 1000, r'$30 saved · This budget has no savings target'),
    ]) {
      await show(tester, saved: 30, target: target, income: income);
      expect(find.text(line), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    }
  });

  testWidgets('Long amounts wrap on a narrow screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(280, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await show(
      tester,
      saved: 9223372036854775807,
      target: 100,
      formatAmount: (value) => 'US\$$value.00',
      textScale: 2,
    );
    expect(find.textContaining('extra'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
