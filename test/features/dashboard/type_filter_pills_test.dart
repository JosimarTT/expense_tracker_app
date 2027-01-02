import 'package:expense_tracker_app/app/theme/app_colors.dart';
import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/features/dashboard/presentation/type_filter_pills.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/presentation/transaction_type_label.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    final dark = theme.brightness == Brightness.dark;
    testWidgets('Type pills use semantic colors when selected (dark: $dark)', (
      tester,
    ) async {
      final semantic = theme.extension<AppSemanticColors>()!;
      final expected = {
        TransactionType.income: (
          semantic.incomeContainer,
          semantic.onIncomeContainer,
        ),
        TransactionType.expense: (
          semantic.expenseContainer,
          semantic.onExpenseContainer,
        ),
        TransactionType.savings: (
          semantic.infoContainer,
          semantic.onInfoContainer,
        ),
      };
      TransactionType? selected;
      late StateSetter update;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          theme: theme,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return Wrap(
                  children: [
                    for (final type in [null, ...TransactionType.values])
                      TransactionTypePill(
                        type: type,
                        selected: selected == type,
                        onSelected: () => update(() => selected = type),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      for (final entry in expected.entries) {
        await tester.tap(find.text(entry.key.label(en)));
        await tester.pumpAndSettle();
        final chip = tester.widget<ChoiceChip>(
          find.widgetWithText(ChoiceChip, entry.key.label(en)),
        );
        expect(chip.selected, isTrue);
        expect(chip.selectedColor, entry.value.$1);
        expect((chip.shape! as StadiumBorder).side.color, entry.value.$2);
        final text = tester.widget<Text>(
          find.descendant(
            of: find.byWidget(chip),
            matching: find.text(entry.key.label(en)),
          ),
        );
        final style = DefaultTextStyle.of(tester.element(find.byWidget(text)));
        expect(style.style.color, entry.value.$2);
        expect(
          _contrast(entry.value.$1, entry.value.$2),
          greaterThanOrEqualTo(4.5),
        );
      }
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      final all = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'All'),
      );
      expect(all.selectedColor, isNull);
      expect(all.selected, isTrue);
    });
  }
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
