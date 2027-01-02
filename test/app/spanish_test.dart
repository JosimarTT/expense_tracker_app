import 'package:drift/native.dart';
import 'package:expense_tracker_app/app/expense_tracker_app.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/core/database/app_database.dart';
import 'package:expense_tracker_app/features/profiles/data/local_category_repository.dart';
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/settings/data/local_settings_repository.dart';
import 'package:expense_tracker_app/features/settings/domain/settings_repository.dart';
import 'package:expense_tracker_app/features/transactions/data/local_transaction_repository.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() async {
    Intl.defaultLocale = null;
    await db.close();
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, Locale phone) async {
    tester.platformDispatcher.localesTestValue = [phone];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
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

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String option) async {
    await tap(tester, find.byKey(const Key('language')));
    await tap(tester, find.text(option).last);
  }

  Future<void> addProfile() => LocalProfileRepository(db).create(
    const LocalProfile(
      id: 'a',
      name: 'Personal',
      currencyCode: 'USD',
      currencyScale: 2,
    ),
  );

  testWidgets('The chosen language applies at once and overrides the phone', (
    tester,
  ) async {
    await tester.runAsync(addProfile);
    await open(tester, const Locale('en', 'US'));
    await tap(tester, find.byKey(const Key('dashboard-tab-3')));
    await scrollTo(tester, find.byKey(const Key('language')));

    await choose(tester, 'Español');
    expect(find.text('Ajustes'), findsWidgets);
    expect(find.text('Settings'), findsNothing);
    expect(
      await tester.runAsync(
        () => LocalSettingsRepository(db).watchLanguageChoice().first,
      ),
      LanguageChoice.spanish,
    );

    // Saved, so it still applies after a restart.
    await close(tester);
    await open(tester, const Locale('en', 'US'));
    expect(find.text('Inicio'), findsOneWidget);

    await tap(tester, find.byKey(const Key('dashboard-tab-3')));
    await scrollTo(tester, find.byKey(const Key('language')));
    await choose(tester, 'Idioma del teléfono');
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Ajustes'), findsNothing);
    await close(tester);
  });

  testWidgets('A first profile gets categories in the chosen language', (
    tester,
  ) async {
    await open(tester, const Locale('en', 'US'));
    await choose(tester, 'Español');
    await tap(tester, find.text('Crea tu primer perfil'));
    await tester.enterText(find.byType(TextFormField), 'Casa');
    await tap(tester, find.byKey(const ValueKey('quick-currency-USD')));
    await tap(tester, find.text('Crear'));

    final names = await tester.runAsync(() async {
      final profile = (await LocalProfileRepository(
        db,
      ).watchProfiles().first).single;
      final categories = await LocalCategoryRepository(db)
          .watchCategories(profile.id)
          .first;
      return [for (final category in categories) category.name];
    });
    expect(names, containsAll(['Supermercado', 'Vivienda', 'Sueldo']));
    expect(names, isNot(contains('Groceries')));
    await close(tester);
  });

  testWidgets('Deleting a profile asks for ELIMINAR', (tester) async {
    await tester.runAsync(addProfile);
    await open(tester, const Locale('es', 'PE'));
    await tap(tester, find.byKey(const Key('dashboard-tab-3')));
    await scrollTo(tester, find.byKey(const Key('delete-profile')));
    await tap(tester, find.byKey(const Key('delete-profile')));
    final confirm = find.byKey(const Key('confirm-delete-profile'));

    await tester.enterText(find.byType(TextField), 'DELETE');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'ELIMINAR');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
    await close(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('Spanish fits a narrow screen at text scale $scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.runAsync(() async {
        await addProfile();
        await LocalTransactionRepository(db).save(
          FinancialTransaction(
            id: 't',
            profileId: 'a',
            amountMinor: 123456789,
            type: TransactionType.expense,
            categoryId: 'groceries',
            occurredAt: DateTime.now(),
          ),
        );
      });
      await open(tester, const Locale('es', 'PE'));

      // An overflow fails the test, so each page is scrolled to its end.
      for (var index = 0; index < 4; index++) {
        await tap(tester, find.byKey(ValueKey('dashboard-tab-$index')));
        for (var step = 0; step < 15; step++) {
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -300),
            warnIfMissed: false,
          );
          await tester.pumpAndSettle();
        }
      }

      await tap(tester, find.byKey(const Key('add-transaction')));
      await tester.binding.handlePopRoute();
      await settle(tester);

      await tap(tester, find.byKey(const Key('dashboard-tab-0')));
      await tap(tester, find.byKey(const Key('dashboard-tab-3')));
      for (final key in ['edit-profile', 'manage-categories']) {
        await tester.scrollUntilVisible(
          find.byKey(Key(key)),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tap(tester, find.byKey(Key(key)));
        await tester.binding.handlePopRoute();
        await settle(tester);
      }
      await close(tester);
    });
  }
}
