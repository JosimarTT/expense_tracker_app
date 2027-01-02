import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:expense_tracker_app/features/settings/domain/settings_repository.dart';
import 'package:expense_tracker_app/app/providers.dart';

import 'dart:async';

import 'package:expense_tracker_app/app/expense_tracker_app.dart';
import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/core/widgets/mascot_image.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/profiles/presentation/welcome_view.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The test font is far wider than Nunito, so the no-scroll check needs it.
  setUpAll(() async {
    final loader = FontLoader('Nunito')
      ..addFont(rootBundle.load('assets/fonts/Nunito-Variable.ttf'));
    await loader.load();
  });

  for (final brightness in Brightness.values) {
    for (final (size, scale) in [
      (const Size(320, 568), 2.0),
      (const Size(390, 844), 1.0),
      (const Size(1280, 800), 1.0),
    ]) {
      testWidgets('welcome fits $brightness at $size with text scale $scale', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var creations = 0;
        var restores = 0;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              languageChoiceProvider.overrideWith(
                (ref) => Stream.value(LanguageChoice.system),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              theme: brightness == Brightness.dark
                  ? AppTheme.dark
                  : AppTheme.light,
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: TextScaler.linear(scale),
                ),
                child: Scaffold(
                  body: WelcomeView(
                    onCreateProfile: () => creations++,
                    onRestoreBackup: () => restores++,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Welcome to Llamita!'), findsOneWidget);
        expect(
          find.text('A simple way to track your spending.'),
          findsOneWidget,
        );
        expect(find.text('A separate space for each budget.'), findsOneWidget);
        final tops = [
          'See your spending clearly',
          'Saved on this device',
          'Separate profiles',
        ].map((title) => tester.getTopLeft(find.text(title)).dy).toList();
        expect(tops, orderedEquals([...tops]..sort()));
        expect(find.textContaining('supported currencies'), findsNothing);
        if (size == const Size(390, 844)) {
          // Both actions are on screen without scrolling.
          expect(
            tester.getRect(find.byType(OutlinedButton)).bottom,
            lessThanOrEqualTo(size.height),
          );
        }
        expect(
          find.textContaining(RegExp('offline|private', caseSensitive: false)),
          findsNothing,
        );
        expect(find.text('Llamita'), findsNothing);
        expect(find.byType(MascotImage), findsOneWidget);
        final circle = tester.widget<Container>(
          find.descendant(
            of: find.byType(MascotImage),
            matching: find.byType(Container),
          ),
        );
        expect(
          (circle.decoration! as BoxDecoration).color,
          (brightness == Brightness.dark ? AppTheme.dark : AppTheme.light)
              .colorScheme
              .primaryContainer,
        );
        expect(find.byType(FilledButton), findsOneWidget);
        expect(find.textContaining('150+'), findsNothing);
        expect(find.textContaining('Spending Rings'), findsNothing);
        await tester.ensureVisible(find.text('Create your first profile'));
        await tester.pumpAndSettle();
        final button = find.byType(FilledButton);
        expect(tester.getSize(button).height, greaterThanOrEqualTo(54));
        await tester.tap(button);
        expect(creations, 1);
        final restore = find.byType(OutlinedButton);
        await tester.ensureVisible(restore);
        await tester.pumpAndSettle();
        await tester.tap(restore);
        expect(restores, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('loading and storage failure do not show the welcome screen', (
    tester,
  ) async {
    final profiles = StreamController<List<LocalProfile>>();
    addTearDown(profiles.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [profilesProvider.overrideWith((ref) => profiles.stream)],
        child: const ExpenseTrackerApp(),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(WelcomeView), findsNothing);
    profiles.addError(StateError('storage unavailable'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Could not load local profiles'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byType(WelcomeView), findsNothing);
  });

  testWidgets(
    'empty profiles show one creation action and cancel preserves welcome',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [profilesProvider.overrideWith((ref) => Stream.value([]))],
          child: const ExpenseTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeView), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(find.byTooltip('Create profile'), findsNothing);
      await tester.ensureVisible(find.text('Create your first profile'));
      await tester.tap(find.text('Create your first profile'));
      await tester.pumpAndSettle();
      expect(find.text('Create local profile'), findsOneWidget);
      await tester.ensureVisible(find.text('Cancel'));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeView), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
