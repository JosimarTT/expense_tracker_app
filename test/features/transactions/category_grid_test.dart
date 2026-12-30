import 'package:expense_tracker_app/app/theme/app_theme.dart';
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
    double scale = 1,
    bool enabled = true,
  }) async {
    var selected = names.first;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery.withClampedTextScaling(
          minScaleFactor: scale,
          maxScaleFactor: scale,
          child: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: Column(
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
    // Two rows of four.
    final names = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'];
    await show(tester, names);
    expect(columns(tester, names), 4);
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
    await tester.tap(tile('F'));
    await tester.pumpAndSettle();
    expect(content(), before);
    expect(
      border('F'),
      BorderSide(color: AppTheme.light.colorScheme.primary, width: 2),
    );
    final badge = tester.getRect(find.byType(SelectionBadge));
    final selected = tester.getRect(tile('F'));
    expect(badge.topRight, selected.topRight + const Offset(5, -5));
    for (final name in names.where((name) => name != 'F')) {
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

  testWidgets('A long word lowers the number of columns', (tester) async {
    // The test font is as wide as it is high: 13px a letter.
    final short = ['Food', 'Car', 'Pets', 'Gym', 'Rent'];
    await show(tester, short);
    expect(columns(tester, short), 4);

    final long = ['Food', 'Car', 'Groceries', 'Gym', 'Rent'];
    await show(tester, long);
    expect(columns(tester, long), 2);
    expect(tester.getRect(tile('Car')).right, 342);
  });

  testWidgets('Two words wrap, and a word that never fits gets an ellipsis', (
    tester,
  ) async {
    const long = 'Extraordinarily-long';
    await show(tester, ['Dining out', long, 'Pets'], width: 272, scale: 2);
    expect(tester.takeException(), isNull);
    RenderParagraph text(String name) => tester.renderObject(find.text(name));
    expect(columns(tester, ['Dining out', long, 'Pets']), 2);
    expect(text(long).didExceedMaxLines, isTrue);
    expect(text(long).size.height, text('Pets').size.height);
    await tester.longPress(tile(long));
    await tester.pumpAndSettle();
    expect(find.text(long), findsNWidgets(2));
  });
}
