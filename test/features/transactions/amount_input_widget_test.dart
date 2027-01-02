import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/schedules/domain/transaction_schedule.dart';
import 'package:expense_tracker_app/features/schedules/presentation/schedule_editor_dialog.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/presentation/transaction_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_tracker_app/features/profiles/domain/category.dart';

void main() {
  const categories = [
    TransactionCategory(
      id: 'food',
      name: 'Food',
      type: TransactionType.expense,
      iconKey: 'restaurant',
      colorArgb: 0xFFBDBAB6,
      defaultBudgetBucket: 'needs',
    ),
  ];
  for (final scheduled in [false, true]) {
    testWidgets(
      '${scheduled ? 'Schedule' : 'Transaction'} amount reads a typed '
      'thousands separator across rebuilds',
      (tester) async {
        const profile = LocalProfile(
          id: 'a',
          name: 'Personal',
          currencyCode: 'USD',
          currencyScale: 2,
        );
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              theme: AppTheme.light,
              home: Scaffold(
                body: scheduled
                    ? const ScheduleEditorDialog(
                        profile: profile,
                        categories: categories,
                      )
                    : const TransactionDialog(
                        profile: profile,
                        categories: categories,
                      ),
              ),
            ),
          ),
        );
        final field = find.widgetWithText(TextField, 'Amount (USD)');
        String text() => tester.widget<TextField>(field).controller!.text;
        // Changing a switch rebuilds the form between two keystrokes.
        Future<void> rebuild() async {
          final toggle = find.byType(SwitchListTile);
          await tester.ensureVisible(toggle);
          await tester.tap(toggle);
          await tester.pumpAndSettle();
        }

        await tester.enterText(field, '1,');
        for (final key in ['0', '0', '0']) {
          await rebuild();
          await tester.enterText(field, '${text()}$key');
        }
        expect(text(), '1000');
      },
    );
  }

  for (final (code, scale, valid) in [
    ('JPY', 0, '125'),
    ('USD', 2, '12.50'),
    ('KWD', 3, '12.500'),
  ]) {
    for (final scheduled in [false, true]) {
      testWidgets(
        '${scheduled ? 'Schedule' : 'Transaction'} restricts $code amount input',
        (tester) async {
          final profile = LocalProfile(
            id: 'a',
            name: 'Personal',
            currencyCode: code,
            currencyScale: scale,
          );
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                theme: AppTheme.light,
                home: Scaffold(
                  body: scheduled
                      ? ScheduleEditorDialog(
                          profile: profile,
                          categories: categories,
                        )
                      : TransactionDialog(
                          profile: profile,
                          categories: categories,
                        ),
                ),
              ),
            ),
          );
          final field = find.widgetWithText(TextField, 'Amount ($code)');
          await tester.ensureVisible(field);
          await tester.enterText(field, valid);
          expect(tester.widget<TextField>(field).controller!.text, valid);
          for (final invalid in [
            'letters',
            '-12',
            '1,2,5',
            if (scale == 0) '1,25',
            '12..50',
            '${valid}0.1',
            if (scale > 0) '${valid}1' else '12.5',
          ]) {
            await tester.enterText(field, invalid);
            expect(tester.widget<TextField>(field).controller!.text, valid);
          }
          if (scale == 2) {
            await tester.enterText(field, '1,25');
            expect(tester.widget<TextField>(field).controller!.text, '1.25');
          }
          await tester.enterText(field, '');
          expect(tester.widget<TextField>(field).controller!.text, isEmpty);
        },
      );
    }
  }

  for (final scheduled in [false, true]) {
    testWidgets(
      '${scheduled ? 'Schedule' : 'Transaction'} amount uses the locale comma',
      (tester) async {
        tester.platformDispatcher.localeTestValue = const Locale('de', 'DE');
        addTearDown(tester.platformDispatcher.clearLocaleTestValue);
        const profile = LocalProfile(
          id: 'a',
          name: 'Personal',
          currencyCode: 'EUR',
          currencyScale: 2,
        );
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              theme: AppTheme.light,
              home: Scaffold(
                body: scheduled
                    ? ScheduleEditorDialog(
                        profile: profile,
                        categories: categories,
                        existing: TransactionSchedule(
                          id: 's',
                          profileId: 'a',
                          name: 'Rent',
                          amountMinor: 1250,
                          type: TransactionType.expense,
                          categoryId: 'food',
                          startDate: DateTime(2026, 10, 14),
                        ),
                      )
                    : TransactionDialog(
                        profile: profile,
                        categories: categories,
                        existing: FinancialTransaction(
                          id: 't',
                          profileId: 'a',
                          notes: '',
                          amountMinor: 1250,
                          type: TransactionType.expense,
                          categoryId: 'food',
                          occurredAt: DateTime.utc(2026, 10, 14),
                        ),
                      ),
              ),
            ),
          ),
        );
        final field = find.widgetWithText(TextField, 'Amount (EUR)');
        String text() => tester.widget<TextField>(field).controller!.text;
        expect(text(), '12,50');
        await tester.enterText(field, '3.75');
        expect(text(), '3,75');
      },
    );
  }
}
