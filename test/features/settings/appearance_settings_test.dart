import 'package:drift/native.dart';
import 'package:expense_tracker_app/app/expense_tracker_app.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/app/theme/app_palette.dart';
import 'package:expense_tracker_app/core/database/app_database.dart';
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/settings/data/local_settings_repository.dart';
import 'package:expense_tracker_app/features/settings/domain/settings_repository.dart';
import 'package:expense_tracker_app/features/settings/presentation/appearance_settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/finders.dart';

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
      // The saved row keeps the default palette.
      expect(await repository.watchPaletteChoice().first, PaletteChoice.sky);
      await repository.setThemeChoice(ThemeChoice.light);
      expect(await repository.watchThemeChoice().first, ThemeChoice.light);
      expect(await db.select(db.appSettings).get(), hasLength(1));
    },
  );

  test(
    'the palette defaults to sky and is saved apart from the theme',
    () async {
      final repository = LocalSettingsRepository(db);
      expect(await repository.watchPaletteChoice().first, PaletteChoice.sky);
      // Saving the palette first leaves the theme at its default.
      await repository.setPaletteChoice(PaletteChoice.sage);
      expect(await repository.watchThemeChoice().first, ThemeChoice.system);
      await repository.setThemeChoice(ThemeChoice.dark);
      expect(await repository.watchPaletteChoice().first, PaletteChoice.sage);
      await repository.setPaletteChoice(PaletteChoice.sky);
      expect(await repository.watchThemeChoice().first, ThemeChoice.dark);
      expect(await repository.watchPaletteChoice().first, PaletteChoice.sky);
      expect(await db.select(db.appSettings).get(), hasLength(1));
    },
  );

  test(
    'the active profile is saved apart from appearance and cleared on delete',
    () async {
      final repository = LocalSettingsRepository(db);
      final profiles = LocalProfileRepository(db);
      await profiles.create(
        const LocalProfile(
          id: 'a',
          name: 'Personal',
          currencyCode: 'USD',
          currencyScale: 2,
        ),
      );
      expect(await repository.watchActiveProfileId().first, isNull);
      await repository.setThemeChoice(ThemeChoice.dark);
      await repository.setActiveProfileId('a');
      await repository.setPaletteChoice(PaletteChoice.sage);
      expect(await repository.watchActiveProfileId().first, 'a');
      expect(await repository.watchThemeChoice().first, ThemeChoice.dark);
      await profiles.deletePermanently('a');
      expect(await repository.watchActiveProfileId().first, isNull);
      expect(await repository.watchPaletteChoice().first, PaletteChoice.sage);
    },
  );

  test('due reminders are off by default and saved apart', () async {
    final repository = LocalSettingsRepository(db);
    expect(await repository.watchDueReminders().first, isFalse);
    await repository.setThemeChoice(ThemeChoice.dark);
    expect(await repository.watchDueReminders().first, isFalse);
    await repository.setDueReminders(true);
    expect(await repository.watchDueReminders().first, isTrue);
    expect(await repository.watchThemeChoice().first, ThemeChoice.dark);
    await repository.setDueReminders(false);
    expect(await repository.watchDueReminders().first, isFalse);
  });

  for (final device in Brightness.values) {
    testWidgets('Appearance rows restyle the app on a $device device', (
      tester,
    ) async {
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
      await tester.tap(findTooltip('Settings'));
      await settle(tester);

      final settings = find.byType(AppearanceSettings);
      final darkMode = find.byKey(const Key('dark-mode'));
      final other = device == Brightness.dark
          ? Brightness.light
          : Brightness.dark;
      ThemeData theme() => Theme.of(tester.element(settings));
      void expectShown(Brightness shown) {
        expect(
          tester.widget<SwitchListTile>(darkMode).value,
          shown == Brightness.dark,
        );
        expect(theme().brightness, shown);
      }

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await settle(tester);
      }

      await tester.scrollUntilVisible(
        settings,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(theme().colorScheme.primary, AppPalette.sky.primary);
      final circles = [
        for (final name in ['sky', 'honey', 'sage'])
          tester.getTopLeft(find.byKey(ValueKey('palette-$name'))).dx,
      ];
      expect(circles, [...circles]..sort());
      // Follows the device until dark mode is first changed.
      expectShown(device);
      tester.platformDispatcher.platformBrightnessTestValue = other;
      await tester.pumpAndSettle();
      expectShown(other);
      await tap(darkMode);
      expectShown(device);
      await tap(darkMode);
      expectShown(other);
      tester.platformDispatcher.platformBrightnessTestValue = device;
      await tester.pumpAndSettle();
      expectShown(other);

      final semantics = tester.ensureSemantics();
      for (final (choice, label) in [
        (PaletteChoice.sage, 'Sage'),
        (PaletteChoice.sky, 'Sky'),
        (PaletteChoice.honey, 'Honey'),
      ]) {
        final circle = find.byKey(ValueKey('palette-${choice.name}'));
        await tap(circle);
        final palette = AppPalette.of(choice);
        expect(theme().colorScheme.primary, palette.primary);
        expect(
          theme().scaffoldBackgroundColor,
          other == Brightness.dark
              ? palette.darkScaffoldBg
              : palette.scaffoldBg,
        );
        expect(
          find.descendant(of: settings, matching: find.byIcon(Icons.check)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: circle, matching: find.byIcon(Icons.check)),
          findsOneWidget,
        );
        expect(tester.getSize(circle), const Size.square(48));
        expect(
          tester.getSemantics(
            find.descendant(of: circle, matching: find.byType(InkWell)),
          ),
          isSemantics(label: label, isButton: true, isSelected: true),
        );
      }
      expectShown(other);
      semantics.dispose();
      expect(tester.takeException(), isNull);

      // At 320px and 2x text the circles sit below the title.
      final title = find.text('Color palette');
      final first = find.byKey(const ValueKey('palette-sky'));
      expect(
        tester.getTopLeft(first).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(title).dy),
      );
      tester.view.physicalSize = const Size(800, 800);
      tester.platformDispatcher.textScaleFactorTestValue = 1;
      await tester.pumpAndSettle();
      await tester.ensureVisible(first);
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(first).dy,
        moreOrLessEquals(tester.getCenter(title).dy, epsilon: 1),
      );
      tester.view.physicalSize = const Size(320, 800);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
    });
  }
}
