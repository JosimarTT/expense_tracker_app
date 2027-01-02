import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/database/app_database.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/core/widgets/adaptive_form.dart';
import 'package:expense_tracker_app/core/widgets/date_field.dart';
import 'package:expense_tracker_app/core/widgets/selection_badge.dart';
import 'package:expense_tracker_app/features/profiles/data/local_category_repository.dart';
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/category.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/transactions/data/local_transaction_repository.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/presentation/category_grid.dart';
import 'package:expense_tracker_app/features/transactions/presentation/transaction_dialog.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/transactions.dart';

const profile = LocalProfile(
  id: 'a',
  name: 'Personal',
  currencyCode: 'USD',
  currencyScale: 2,
);

TransactionCategory category(
  String id, {
  TransactionType type = TransactionType.expense,
  bool isArchived = false,
  int? limit,
}) => TransactionCategory(
  id: id,
  name: id,
  type: type,
  iconKey: 'category',
  colorArgb: 0xFF93B7E0,
  isArchived: isArchived,
  defaultBudgetBucket: null,
  monthlyLimitMinor: limit,
);

void main() {
  late AppDatabase db;
  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await LocalProfileRepository(db).create(profile);
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, TransactionDialog dialog) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAdaptiveForm<void>(
                  context: context,
                  builder: (_) => dialog,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  String selectedCategory(WidgetTester tester) =>
      tester.widget<CategoryGrid>(find.byType(CategoryGrid)).selectedId;
  DateTime date(WidgetTester tester) =>
      tester.widget<DateField>(find.byType(DateField)).value!;

  testWidgets('A new entry starts on the recent category of each type', (
    tester,
  ) async {
    await open(
      tester,
      TransactionDialog(
        profile: profile,
        categories: [
          category('food'),
          category('car'),
          category('salary', type: TransactionType.income),
          category('gift', type: TransactionType.income),
        ],
        initialDate: DateTime(2025, 3, 4, 5, 6),
        recentCategoryIds: const {
          TransactionType.expense: 'car',
          TransactionType.income: 'gift',
        },
      ),
    );
    expect(selectedCategory(tester), 'car');
    expect(date(tester), DateTime(2025, 3, 4, 5, 6));

    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    expect(selectedCategory(tester), 'gift');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('An unusable recent category falls back to the first one', (
    tester,
  ) async {
    await open(
      tester,
      TransactionDialog(
        profile: profile,
        categories: [category('food'), category('old', isArchived: true)],
        recentCategoryIds: const {TransactionType.expense: 'old'},
      ),
    );
    expect(selectedCategory(tester), 'food');
    expect(find.text('Duplicate'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('The grid offers active categories of the type and saves one', (
    tester,
  ) async {
    await open(
      tester,
      TransactionDialog(
        profile: profile,
        categories: [
          category('dining'),
          category('groceries'),
          category('old', isArchived: true),
          category('salary', type: TransactionType.income),
        ],
      ),
    );
    expect(find.text('dining'), findsOneWidget);
    expect(find.text('old'), findsNothing);
    expect(find.text('salary'), findsNothing);

    await tester.enterText(find.byType(TextField).first, '12.50');
    await tester.tap(find.text('groceries'));
    await tester.pumpAndSettle();
    expect(selectedCategory(tester), 'groceries');
    await tester.tap(find.text('Save'));
    await settle(tester);
    final rows = (await tester.runAsync(
      () => LocalTransactionRepository(db).watchAll('a').first,
    ))!;
    expect(rows.single.categoryId, 'groceries');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('A double tap on Save adds one entry and closes only the form', (
    tester,
  ) async {
    await open(
      tester,
      TransactionDialog(profile: profile, categories: [category('dining')]),
    );
    await tester.enterText(find.byType(TextField).first, '12.50');
    await tester.enterText(find.byType(TextField).last, '  lunch  ');
    await tester.tap(find.text('Save'));
    await tester.tap(find.text('Save'));
    await settle(tester);
    final rows = (await tester.runAsync(
      () => LocalTransactionRepository(db).watchAll('a').first,
    ))!;
    expect(rows.single.notes, 'lunch');
    expect(find.text('Open'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  for (final archived in [false, true]) {
    testWidgets(
      'Duplicate adds a copy dated today (archived category: $archived)',
      (tester) async {
        final original = FinancialTransaction(
          id: 'original',
          profileId: 'a',
          notes: 'Lunch',
          amountMinor: 1250,
          type: TransactionType.expense,
          categoryId: 'dining',
          occurredAt: DateTime(2025, 1, 2, 9),
        );
        final repository = LocalTransactionRepository(db);
        await tester.runAsync(() async {
          await repository.save(original);
          if (archived) {
            await LocalCategoryRepository(
              db,
            ).setArchived(profileId: 'a', categoryId: 'dining', archived: true);
          }
        });
        await open(
          tester,
          TransactionDialog(
            profile: profile,
            categories: [
              category('groceries'),
              category('dining', isArchived: archived),
            ],
            existing: original,
          ),
        );
        await tester.enterText(find.byType(TextField).first, '20.00');
        await tester.tap(find.text('Duplicate'));
        await tester.pumpAndSettle();

        expect(find.text('Add transaction'), findsOneWidget);
        expect(find.text('Duplicate'), findsNothing);
        expect(DateUtils.isSameDay(date(tester), DateTime.now()), isTrue);
        final copyCategory = archived ? 'groceries' : 'dining';
        expect(selectedCategory(tester), copyCategory);

        await tester.tap(find.text('Save'));
        await settle(tester);
        final rows = (await tester.runAsync(
          () => repository.watchAll('a').first,
        ))!;
        expect(rows, hasLength(2));
        final kept = rows.singleWhere((row) => row.id == 'original');
        expect(kept.amountMinor, 1250);
        expect(kept.categoryId, 'dining');
        expect(kept.occurredAt, original.occurredAt);
        final copy = rows.singleWhere((row) => row.id != 'original');
        expect(copy.amountMinor, 2000);
        expect(copy.notes, 'Lunch');
        expect(copy.categoryId, copyCategory);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );
  }

  for (final width in [390.0, 800.0]) {
    testWidgets('The check at the right edge is not cut off at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // A name longer than the row makes its tile as wide as the grid.
      final long = 'word ' * 30;
      await open(
        tester,
        TransactionDialog(
          profile: profile,
          categories: [category('a'), category(long)],
          recentCategoryIds: {TransactionType.expense: long},
        ),
      );
      final badge = tester.getRect(find.byType(SelectionBadge));
      final gridRight = tester.getRect(find.byType(CategoryGrid)).right;
      // Inside the window's 12px padding.
      expect(badge.right, closeTo(gridRight - 7, 0.01));

      final view = tester.binding.renderViews.single;
      final pixels = (await tester.runAsync(() async {
        // ignore: invalid_use_of_protected_member
        final image = await (view.layer! as OffsetLayer).toImage(
          Rect.fromCenter(
            center: badge.centerRight - const Offset(3, 0),
            width: 1,
            height: 1,
          ),
        );
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        image.dispose();
        return data;
      }))!;
      final primary = AppTheme.light.colorScheme.primary;
      expect(pixels.getUint32(0) >> 8, primary.toARGB32() & 0xFFFFFF);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  }

  testWidgets('The switch offers only the types with an active category', (
    tester,
  ) async {
    await open(
      tester,
      TransactionDialog(
        profile: profile,
        categories: [
          category('food'),
          category('salary', type: TransactionType.income),
          category('old', type: TransactionType.savings, isArchived: true),
        ],
      ),
    );
    final types = tester.widget<SegmentedButton<TransactionType>>(
      find.byType(SegmentedButton<TransactionType>),
    );
    expect(types.segments.map((segment) => segment.value), [
      TransactionType.income,
      TransactionType.expense,
    ]);
    expect(types.selected, {TransactionType.expense});
    expect(
      tester.getRect(find.byType(SegmentedButton<TransactionType>)).bottom,
      lessThan(tester.getRect(find.byType(TextField).first).top),
    );

    await tester.showKeyboard(find.byType(TextField).first);
    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.text('salary'), findsOneWidget);
    expect(find.text('food'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('The type switch stacks when its labels do not fit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(
      tester,
      TransactionDialog(
        profile: profile,
        categories: [
          category('food'),
          category('salary', type: TransactionType.income),
          category('fund', type: TransactionType.savings),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.text('Expense')).top,
      greaterThan(tester.getRect(find.text('Income')).bottom),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('Saving an expense over its category limit shows a note', (
    tester,
  ) async {
    final note = find.text(r'dining is $0.01 over its monthly limit.');
    Future<void> add(String amount, {bool fromSavings = false}) async {
      await open(
        tester,
        TransactionDialog(
          profile: profile,
          categories: [category('dining', limit: 1000)],
        ),
      );
      await tester.enterText(find.byType(TextField).first, amount);
      if (fromSavings) {
        await tester.tap(find.byKey(const Key('paid-from-savings')));
        await tester.pump();
      }
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.byType(TransactionDialog), findsNothing);
    }

    await add('50.00', fromSavings: true);
    expect(find.byType(SnackBar), findsNothing);
    // Exactly at the limit is not over it.
    await add('10.00');
    expect(find.byType(SnackBar), findsNothing);
    await add('0.01');
    expect(note, findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('The type switch stays in one row on a 369dp phone', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final loader = FontLoader('Nunito')
        ..addFont(rootBundle.load('assets/fonts/Nunito-Variable.ttf'));
      await loader.load();
    });
    tester.view.physicalSize = const Size(1200, 2640);
    tester.view.devicePixelRatio = 3.25;
    addTearDown(tester.view.reset);
    await open(
      tester,
      TransactionDialog(
        profile: profile,
        categories: [
          category('food'),
          category('salary', type: TransactionType.income),
          category('fund', type: TransactionType.savings),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
    final top = tester.getRect(find.text('Income')).top;
    expect(tester.getRect(find.text('Expense')).top, top);
    expect(tester.getRect(find.text('Savings')).top, top);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('The sheet keeps its height when the type changes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await open(
      tester,
      TransactionDialog(
        profile: profile,
        categories: [
          category('food'),
          category('salary', type: TransactionType.income),
        ],
      ),
    );
    final top = tester.getRect(find.text('Add transaction')).top;
    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Add transaction')).top, top);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
