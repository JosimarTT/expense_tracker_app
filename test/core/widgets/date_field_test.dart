import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/core/widgets/date_field.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> show(
    WidgetTester tester, {
    DateTime? value,
    VoidCallback? onTap,
    VoidCallback? onClear,
  }) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      theme: AppTheme.light,
      home: Scaffold(
        body: DateField(
          label: 'End date (optional)',
          value: value,
          onTap: onTap,
          onClear: onClear,
        ),
      ),
    ),
  );

  testWidgets('Looks like an input and opens from anywhere on it', (
    tester,
  ) async {
    var taps = 0;
    await show(tester, onTap: () => taps++, onClear: () {});
    expect(find.byType(InputDecorator), findsOneWidget);
    expect(find.text('End date (optional)'), findsOneWidget);
    expect(find.byIcon(Icons.calendar_today_outlined), findsOneWidget);
    expect(find.byTooltip('Clear date'), findsNothing);
    final field = tester.getRect(find.byType(DateField));
    await tester.tapAt(field.centerLeft + const Offset(4, 0));
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    expect(taps, 2);
  });

  testWidgets('Clear removes the date without opening the picker', (
    tester,
  ) async {
    var taps = 0;
    var clears = 0;
    await show(tester, onTap: () {}, onClear: () {});
    final emptyHeight = tester.getSize(find.byType(DateField)).height;
    await show(
      tester,
      value: DateTime(2026, 12, 7),
      onTap: () => taps++,
      onClear: () => clears++,
    );
    expect(find.text('Dec 7, 2026'), findsOneWidget);
    expect(tester.getSize(find.byType(DateField)).height, emptyHeight);
    await tester.tap(find.byTooltip('Clear date'));
    expect((taps, clears), (0, 1));
  });

  testWidgets('A disabled date shows its value but no clear button', (
    tester,
  ) async {
    await show(tester, value: DateTime(2026, 12, 7), onClear: () {});
    expect(find.text('Dec 7, 2026'), findsOneWidget);
    expect(find.byTooltip('Clear date'), findsNothing);
    expect(
      tester
          .widget<InputDecorator>(find.byType(InputDecorator))
          .decoration
          .enabled,
      isFalse,
    );
  });
}
