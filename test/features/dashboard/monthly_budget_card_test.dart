import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/features/budgets/domain/budget_calculator.dart';
import 'package:expense_tracker_app/features/budgets/domain/budget_rule.dart';
import 'package:expense_tracker_app/features/dashboard/presentation/monthly_budget_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final needs = BudgetBucket(id: 'needs', name: 'Needs', allocationBps: 8000);
  final savings = BudgetBucket(
    id: 'savings',
    name: 'Savings',
    allocationBps: 2000,
  );

  Future<void> show(
    WidgetTester tester, {
    required int income,
    required int needsTarget,
  }) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      theme: AppTheme.light,
      home: Scaffold(
        body: MonthlyBudgetCard(
          rule: BudgetRule(
            id: 'budget',
            profileId: 'profile',
            name: 'Budget',
            month: DateTime(2026, 9),
            buckets: [needs, savings],
          ),
          summary: BudgetSummary(
            incomeMinor: income,
            expenseMinor: 50,
            buckets: [
              BucketProgress(
                bucket: needs,
                targetMinor: needsTarget,
                spentMinor: 50,
              ),
              BucketProgress(
                bucket: savings,
                targetMinor: income - needsTarget,
                spentMinor: 0,
              ),
            ],
          ),
          formatAmount: (value) => '\$$value',
          onEdit: () {},
          onDelete: () {},
        ),
      ),
    ),
  );

  final incomeNote = find.textContaining("Add this month's income");

  testWidgets('Without income, spending shows no limit and is not over', (
    tester,
  ) async {
    await show(tester, income: 0, needsTarget: 0);
    expect(incomeNote, findsOneWidget);
    expect(find.text('Needs · 80%'), findsOneWidget);
    expect(find.text(r'$50 spent'), findsOneWidget);
    expect(find.textContaining('over'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('With income, spending above the limit is over', (tester) async {
    await show(tester, income: 50, needsTarget: 40);
    expect(incomeNote, findsNothing);
    expect(find.text(r'$10 over'), findsOneWidget);
    expect(find.text(r'$50 of $40'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
  });
}
