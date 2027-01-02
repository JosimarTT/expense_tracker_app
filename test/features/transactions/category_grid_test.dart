import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/core/widgets/selection_badge.dart';
import 'package:expense_tracker_app/features/profiles/domain/category.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_avatar.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/presentation/category_grid.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

TransactionCategory category(String name) => TransactionCategory(
  id: name,
  name: name,
  type: TransactionType.expense,
  iconKey: 'category',
  colorArgb: 0xFF93B7E0,
  defaultBudgetBucket: 'needs',
);

void main() {
  Finder tile(String id) => find.byKey(ValueKey('category-$id'));

  Future<void> show(
    WidgetTester tester,
    List<String> names, {
    double width = 342,
    bool enabled = true,
  }) async {
    var selected = names.first;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        theme: AppTheme.light,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const TextField(),
                  StatefulBuilder(
                    builder: (context, setState) => CategoryGrid(
                      categories: [for (final name in names) category(name)],
                      selectedId: selected,
                      onSelected: enabled
                          ? (id) => setState(() => selected = id)
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The number of tiles in the first row.
  int columns(WidgetTester tester, List<String> names) {
    final top = tester.getRect(tile(names.first)).top;
    return names.where((name) => tester.getRect(tile(name)).top == top).length;
  }

  testWidgets('One tap selects a category and closes the keyboard', (
    tester,
  ) async {
    await show(tester, ['Food', 'Car', 'Pets']);
    final check = find.byIcon(Icons.check);
    expect(find.descendant(of: tile('Food'), matching: check), findsOneWidget);
    expect(
      tester.getSemantics(tile('Food')),
      isSemantics(
        label: 'Food',
        isButton: true,
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );

    await tester.showKeyboard(find.byType(TextField));
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tap(tile('Pets'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    expect(check, findsOneWidget);
    expect(find.descendant(of: tile('Pets'), matching: check), findsOneWidget);
    expect(
      tester.getSemantics(tile('Food')),
      isSemantics(label: 'Food', isSelected: false),
    );
  });

  testWidgets('Only the selected tile has a border and a corner check', (
    tester,
  ) async {
    // Two rows of three: a one-letter tile is 69px wide, plus 24 of padding.
    final names = ['A', 'B', 'C', 'D', 'E', 'F'];
    await show(tester, names, width: 250);
    expect(columns(tester, names), 3);
    BorderSide border(String name) {
      final material = tester.widget<Material>(
        find.descendant(of: tile(name), matching: find.byType(Material)),
      );
      return (material.shape! as RoundedRectangleBorder).side;
    }

    List<Rect> content() => [
      for (final name in names) ...[
        tester.getRect(tile(name)),
        tester.getRect(find.text(name)),
        tester.getRect(
          find.descendant(
            of: tile(name),
            matching: find.byType(CategoryAvatar),
          ),
        ),
      ],
    ];
    final before = content();

    // It has neighbors on every side but the bottom.
    await tester.tap(tile('E'));
    await tester.pumpAndSettle();
    expect(content(), before);
    expect(
      border('E'),
      BorderSide(color: AppTheme.light.colorScheme.primary, width: 2),
    );
    final badge = tester.getRect(find.byType(SelectionBadge));
    final selected = tester.getRect(tile('E'));
    expect(badge.topRight, selected.topRight + const Offset(5, -5));
    for (final name in names.where((name) => name != 'E')) {
      expect(border(name), BorderSide.none);
      expect(badge.overlaps(tester.getRect(tile(name))), isFalse);
    }
  });

  testWidgets('A disabled grid ignores taps', (tester) async {
    await show(tester, ['Food', 'Car'], enabled: false);
    await tester.tap(tile('Car'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: tile('Food'), matching: find.byIcon(Icons.check)),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(tile('Car')),
      isSemantics(isEnabled: false, hasTapAction: false),
    );
  });

  testWidgets('Tinted tiles are flow, and fill every row but the last', (
    tester,
  ) async {
    // The test font is as wide as it is high: 13px a letter.
    const names = ['Food', 'Car', 'Groceries', 'Gym'];
    await show(tester, names);
    // A tile needs 6 + 32 + 6 + its name + 12, and the window pads by 12.
    expect(columns(tester, names), 2);
    expect(tester.getRect(tile('Food')).left, 12);
    expect(tester.getRect(tile('Car')).right, closeTo(330, 0.01));
    expect(tester.getRect(tile('Groceries')).left, 12);
    // The last row keeps the natural widths.
    expect(tester.getSize(tile('Gym')).width, closeTo(95, 2));
    final icon = tester.getRect(
      find.descendant(of: tile('Food'), matching: find.byType(CategoryAvatar)),
    );
    final name = tester.getRect(find.text('Food'));
    expect(icon.size, const Size(32, 32));
    expect(name.left, greaterThan(icon.right));
    expect(name.center.dy, icon.center.dy);
    expect(tester.getSize(tile('Food')).height, 48);
    // The selected tile keeps the category's tint too.
    for (final id in ['Food', 'Car']) {
      expect(
        tester
            .widget<Material>(
              find.descendant(of: tile(id), matching: find.byType(Material)),
            )
            .color,
        CategoryAvatar.rowTint(AppTheme.light.colorScheme, 0xFF93B7E0),
      );
    }
  });

  testWidgets('A name wider than the row wraps in full', (tester) async {
    const long = 'Entertainment and subscriptions';
    await show(tester, ['Pets', long], width: 200);
    expect(tester.takeException(), isNull);
    RenderParagraph text(String name) => tester.renderObject(find.text(name));
    expect(text(long).didExceedMaxLines, isFalse);
    expect(text(long).size.height, greaterThan(text('Pets').size.height));
    expect(tester.getSize(tile(long)).width, lessThanOrEqualTo(200));
    await tester.longPress(tile(long));
    await tester.pumpAndSettle();
    expect(find.text(long), findsNWidgets(2));
  });

  testWidgets('Three rows show, and the window opens at the selection', (
    tester,
  ) async {
    final window = find.byType(Scrollbar);
    await show(tester, ['Food', 'Car']);
    expect(tester.getSize(window).height, 72);

    // One long name to a row, with the last one selected.
    final names = [for (var i = 0; i < 6; i++) 'Category number $i'];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: CategoryGrid(
                categories: [for (final name in names) category(name)],
                selectedId: names.last,
                onSelected: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(window).height, 184);
    expect(tile(names.last).hitTestable(), findsOneWidget);
    expect(tile(names.first).hitTestable(), findsNothing);
  });
}
