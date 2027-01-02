import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/core/widgets/app_dropdown.dart';
import 'package:expense_tracker_app/core/widgets/selected_row_fill.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const long = 'A very long category name that cannot fit on a single line';
  const options = [
    DropdownOption(value: 'needs', label: 'Needs', leading: Icon(Icons.home)),
    DropdownOption(value: 'wants', label: 'Wants', leading: Icon(Icons.star)),
  ];

  final field = find.byType(AppDropdown<String>);
  final check = find.byIcon(Icons.check_circle);
  final menu = find.byWidgetPredicate(
    (widget) =>
        widget is Material &&
        widget.shape ==
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
  );
  Finder rowWithCheck(String label) =>
      find.ancestor(of: check, matching: find.widgetWithText(Row, label));

  Future<void> open(WidgetTester tester) async {
    await tester.tap(field);
    await tester.pumpAndSettle();
  }

  for (final brightness in Brightness.values) {
    final theme = brightness == Brightness.dark
        ? AppTheme.dark
        : AppTheme.light;

    Future<void> show(
      WidgetTester tester, {
      bool enabled = true,
      ValueChanged<String?>? onChanged,
      Alignment alignment = Alignment.topCenter,
      Widget? above,
    }) {
      var value = 'needs';
      return tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          theme: theme,
          home: Scaffold(
            body: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: alignment,
              child: StatefulBuilder(
                builder: (context, setState) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ?above,
                    AppDropdown<String>(
                      value: value,
                      decoration: const InputDecoration(labelText: 'Bucket'),
                      options: options,
                      onChanged: enabled
                          ? (next) {
                              setState(() => value = next!);
                              onChanged?.call(next);
                            }
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('marks only the selected row in $brightness', (tester) async {
      String? chosen;
      await show(tester, onChanged: (value) => chosen = value);
      expect(check, findsNothing);

      await open(tester);
      expect(menu, findsOneWidget);
      expect(check, findsOneWidget);
      expect(rowWithCheck('Needs'), findsOneWidget);
      final fill = selectedRowFill(
        theme.colorScheme,
        theme.colorScheme.surface,
      );
      expect(
        find.ancestor(
          of: check,
          matching: find.byWidgetPredicate(
            (widget) => widget is ColoredBox && widget.color == fill,
          ),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Wants').last);
      await tester.pumpAndSettle();
      expect(chosen, 'wants');
      expect(check, findsNothing);

      await open(tester);
      expect(rowWithCheck('Wants'), findsOneWidget);
    });

    testWidgets('has no gap above or below the rows in $brightness', (
      tester,
    ) async {
      await show(tester);
      await open(tester);
      final rows = find.byType(PopupMenuItem<String>);
      expect(tester.getRect(rows.first).top, tester.getRect(menu).top);
      expect(tester.getRect(rows.last).bottom, tester.getRect(menu).bottom);
    });

    testWidgets('shows the selected icon in the field in $brightness', (
      tester,
    ) async {
      await show(tester);
      expect(find.byIcon(Icons.home), findsOneWidget);
      expect(find.byIcon(Icons.star), findsNothing);
      await open(tester);
      await tester.tap(find.text('Wants').last);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.star), findsOneWidget);
      expect(find.byIcon(Icons.home), findsNothing);
    });

    testWidgets('opens below the field at its width in $brightness', (
      tester,
    ) async {
      await show(tester);
      await open(tester);
      expect(tester.getRect(menu).topLeft, tester.getRect(field).bottomLeft);
      expect(tester.getSize(menu).width, tester.getSize(field).width);
    });

    testWidgets('stays on screen near the bottom in $brightness', (
      tester,
    ) async {
      await show(tester, alignment: Alignment.bottomCenter);
      await open(tester);
      final screen = tester.getSize(find.byType(Scaffold));
      expect(tester.getRect(menu).bottom, lessThanOrEqualTo(screen.height - 8));
    });

    testWidgets('is fully open after 100ms in $brightness', (tester) async {
      await show(tester);
      await tester.tap(field);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final opened = tester.getRect(menu);
      final lastRow = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.widgetWithIcon(Row, Icons.star),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(lastRow.opacity.value, 1);
      await tester.pumpAndSettle();
      expect(tester.getRect(menu), opened);
    });

    testWidgets('opens at once with reduced motion in $brightness', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await show(tester);
      await tester.tap(field);
      await tester.pump();
      await tester.pump();
      final opened = tester.getRect(menu);
      await tester.pumpAndSettle();
      expect(tester.getRect(menu), opened);
    });

    testWidgets('leaves the keyboard closed in $brightness', (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await show(tester, above: TextField(focusNode: focus));
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isTrue);

      await open(tester);
      await tester.tap(find.text('Wants').last);
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('stays closed without onChanged in $brightness', (
      tester,
    ) async {
      await show(tester, enabled: false);
      await open(tester);
      expect(menu, findsNothing);
    });

    testWidgets('fits a long label at large text in $brightness', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          theme: theme,
          home: Scaffold(
            body: AppDropdown<String>(
              value: 'a',
              decoration: const InputDecoration(labelText: 'Category'),
              options: const [DropdownOption(value: 'a', label: long)],
              onChanged: (_) {},
            ),
          ),
        ),
      );
      final closed = tester.getSize(find.text(long)).height;
      await open(tester);
      expect(tester.getSize(find.text(long).last).height, greaterThan(closed));
      expect(tester.takeException(), isNull);
    });
  }
}
