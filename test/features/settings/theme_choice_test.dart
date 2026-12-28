import 'package:drift/native.dart';
import 'package:expense_tracker_app/app/expense_tracker_app.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/core/database/app_database.dart';
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/settings/data/local_settings_repository.dart';
import 'package:expense_tracker_app/features/settings/domain/settings_repository.dart';
import 'package:expense_tracker_app/features/settings/presentation/theme_choice_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  test(
    'the theme choice defaults to system and keeps the latest one',
    () async {
      final repository = LocalSettingsRepository(db);
      expect(await repository.watchThemeChoice().first, ThemeChoice.system);
      await repository.setThemeChoice(ThemeChoice.dark);
      await repository.setThemeChoice(ThemeChoice.light);
      expect(await repository.watchThemeChoice().first, ThemeChoice.light);
      expect(await db.select(db.appSettings).get(), hasLength(1));
    },
  );

  for (final device in Brightness.values) {
    testWidgets('Profile pills override a $device device', (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.platformBrightnessTestValue = device;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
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
      await settle(tester);
      await tester.tap(find.byTooltip('Profile'));
      await settle(tester);

      Brightness shown() =>
          Theme.of(tester.element(find.byType(ThemeChoiceTile))).brightness;
      Future<void> choose(String label) async {
        final row = find.byType(ThemeChoiceTile);
        await tester.ensureVisible(row);
        await tester.pumpAndSettle();
        // Anywhere on the row opens the menu.
        await tester.tap(find.text('Theme'));
        await tester.pumpAndSettle();
        final item = find.widgetWithText(
          CheckedPopupMenuItem<ThemeChoice>,
          label,
        );
        await tester.tap(item);
        await settle(tester);
        expect(
          find.descendant(of: row, matching: find.text(label)),
          findsOneWidget,
        );
        await tester.tap(find.text('Theme'));
        await tester.pumpAndSettle();
        final checked = [
          for (final item
              in tester.widgetList<CheckedPopupMenuItem<ThemeChoice>>(
                find.byType(CheckedPopupMenuItem<ThemeChoice>),
              ))
            if (item.checked) (item.child! as Text).data,
        ];
        expect(checked, [label]);
        await tester.tapAt(const Offset(2, 2));
        await tester.pumpAndSettle();
      }

      await tester.scrollUntilVisible(
        find.byType(ThemeChoiceTile),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(shown(), device);
      await choose('Light');
      expect(shown(), Brightness.light);
      await choose('Dark');
      expect(shown(), Brightness.dark);
      await choose('System');
      expect(shown(), device);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
    });
  }
}
