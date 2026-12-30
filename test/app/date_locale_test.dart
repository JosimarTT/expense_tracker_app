import 'package:drift/native.dart';
import 'package:expense_tracker_app/app/expense_tracker_app.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/core/database/app_database.dart';
import 'package:expense_tracker_app/core/widgets/date_field.dart';
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/transactions/presentation/transaction_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' hide TextDirection;

void main() {
  for (final (locale, date, time, firstDay) in [
    (const Locale('en', 'US'), 'Dec 7, 2026', '2:30\u202fPM', 0),
    (const Locale('en'), 'Dec 7, 2026', '2:30\u202fPM', 0),
    (const Locale('es', 'PE'), '7 Dec 2026', '14:30', 1),
    (const Locale('en', 'GB'), '7 Dec 2026', '14:30', 1),
    (const Locale('ar', 'EG'), '7 Dec 2026', '14:30', 1),
  ]) {
    testWidgets('Dates on a $locale device', (tester) async {
      tester.platformDispatcher.localesTestValue = [locale];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      addTearDown(() => Intl.defaultLocale = null);
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.runAsync(
        () => LocalProfileRepository(db).create(
          const LocalProfile(
            id: 'a',
            name: 'Personal',
            currencyCode: 'USD',
            currencyScale: 2,
          ),
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const ExpenseTrackerApp(),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      final day = DateTime(2026, 12, 7, 14, 30);
      expect(DateFormat.yMMMd().format(day), date);
      expect(DateFormat.jm().format(day), time);

      await tester.tap(find.byKey(const Key('add-transaction')));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(TransactionDialog));
      expect(Directionality.of(context), TextDirection.ltr);
      expect(
        find.widgetWithText(
          DateField,
          DateFormat.yMMMd().format(DateTime.now()),
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(find.byType(DateField));
      await tester.tap(find.byType(DateField));
      await tester.pumpAndSettle();
      final picker = tester.element(find.byType(DatePickerDialog));
      expect(MaterialLocalizations.of(picker).firstDayOfWeekIndex, firstDay);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  }
}
