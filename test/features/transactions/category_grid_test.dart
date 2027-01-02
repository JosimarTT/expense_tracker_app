import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/widgets/selection_badge.dart';
import 'package:expense_tracker_app/features/profiles/domain/category.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_avatar.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/presentation/category_grid.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Doubles only small sizes, as Android's large text settings do.
class SmallTextScaler extends TextScaler {
  const SmallTextScaler();

  @override
  double scale(double fontSize) => fontSize < 20 ? fontSize * 2 : fontSize;

  @override
  double get textScaleFactor => 2;
}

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
    // Two rows of three.
    final names = ['A', 'B', 'C', 'D', 'E', 'F'];
    await show(tester, names);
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

  testWidgets('Three columns of tinted tiles with the icon beside the name', (
    tester,
  ) async {
    // The test font is as wide as it is high: 13px a letter.
    final names = ['Food', 'Car', 'Bus', 'Gym', 'Rent'];
    await show(tester, names);
    expect(columns(tester, names), 3);
    expect(tester.getRect(tile('Bus')).right, 342);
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

  testWidgets('Narrow screens and large text get two columns', (tester) async {
    final names = ['Food', 'Car', 'Pets'];
    await show(tester, names, width: 272);
    expect(columns(tester, names), 2);
    await show(tester, names, scale: 2);
    expect(columns(tester, names), 2);
  });

  testWidgets('Columns follow how much the name grows', (tester) async {
    final names = ['Food', 'Car', 'Pets'];
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: SmallTextScaler()),
          child: Scaffold(
            body: CategoryGrid(
              categories: [for (final name in names) category(name)],
              selectedId: 'Food',
              onSelected: null,
            ),
          ),
        ),
      ),
    );
    expect(columns(tester, names), 2);
  });

  testWidgets('A long word wraps in full and a long press shows the name', (
    tester,
  ) async {
    const long = 'Entertainment';
    const names = ['Gym card', long, 'Pets'];
    await show(tester, names);
    expect(tester.takeException(), isNull);
    RenderParagraph text(String name) => tester.renderObject(find.text(name));
    expect(columns(tester, names), 3);
    expect(text(long).didExceedMaxLines, isFalse);
    expect(text(long).size.height, greaterThan(text('Pets').size.height));
    // Two words wrap, and their neighbors are as high.
    expect(text('Gym card').size.height, 2 * text('Pets').size.height);
    final heights = {
      for (final name in names) tester.getSize(tile(name)).height,
    };
    expect(heights, hasLength(1));
    expect(heights.single, greaterThan(48));
    await tester.longPress(tile(long));
    await tester.pumpAndSettle();
    expect(find.text(long), findsNWidgets(2));
  });
}
