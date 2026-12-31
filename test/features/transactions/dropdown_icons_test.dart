import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/widgets/app_dropdown.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_avatar.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_editor_dialog.dart';
import 'package:expense_tracker_app/features/schedules/presentation/schedule_editor_dialog.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/presentation/transaction_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_tracker_app/features/profiles/domain/category.dart';

void main() {
  const profile = LocalProfile(
    id: 'a',
    name: 'Personal',
    currencyCode: 'USD',
    currencyScale: 2,
  );
  const categories = [
    TransactionCategory(
      id: 'food',
      name: 'Food',
      type: TransactionType.expense,
      iconKey: 'food',
      colorArgb: 0xFF93B7E0,
      defaultBudgetBucket: 'needs',
    ),
    TransactionCategory(
      id: 'salary',
      name: 'Salary',
      type: TransactionType.income,
      iconKey: 'salary',
      colorArgb: 0xFFA3D3A8,
      defaultBudgetBucket: null,
    ),
  ];

  Future<void> show(WidgetTester tester, Widget form) => tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: form),
      ),
    ),
  );

  final typeField = find.byType(AppDropdown<TransactionType>);
  Finder inType(IconData icon) =>
      find.descendant(of: typeField, matching: find.byIcon(icon));
  // The only category of the type, in the transaction form's grid or the
  // schedule form's closed dropdown.
  String categoryIcon(WidgetTester tester) =>
      tester.widget<CategoryAvatar>(find.byType(CategoryAvatar)).iconKey;

  testWidgets('Transaction form shows the icon of the chosen type', (
    tester,
  ) async {
    await show(
      tester,
      const TransactionDialog(profile: profile, categories: categories),
    );
    final types = find.byType(SegmentedButton<TransactionType>);
    Finder inSwitch(IconData icon) =>
        find.descendant(of: types, matching: find.byIcon(icon));
    expect(inSwitch(Icons.call_made_rounded), findsOneWidget);
    expect(inSwitch(Icons.call_received_rounded), findsNothing);
    expect(categoryIcon(tester), 'food');

    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    expect(inSwitch(Icons.call_received_rounded), findsOneWidget);
    expect(inSwitch(Icons.call_made_rounded), findsNothing);
    expect(categoryIcon(tester), 'salary');
  });

  testWidgets('Schedule form shows type and category icons', (tester) async {
    await show(
      tester,
      const ScheduleEditorDialog(profile: profile, categories: categories),
    );
    expect(inType(Icons.call_made_rounded), findsOneWidget);
    expect(categoryIcon(tester), 'food');

    await tester.ensureVisible(typeField);
    await tester.tap(typeField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Income').last);
    await tester.pumpAndSettle();
    expect(inType(Icons.call_received_rounded), findsOneWidget);
    expect(inType(Icons.call_made_rounded), findsNothing);
    expect(categoryIcon(tester), 'salary');
  });

  testWidgets('Category editor shows the type icons', (tester) async {
    await show(tester, const CategoryEditorDialog(profile: profile));
    await tester.ensureVisible(typeField);
    await tester.tap(typeField);
    await tester.pumpAndSettle();
    for (final icon in [
      Icons.call_made_rounded,
      Icons.call_received_rounded,
      Icons.savings_rounded,
    ]) {
      expect(find.byIcon(icon), findsAtLeastNWidgets(1));
    }
  });
}
