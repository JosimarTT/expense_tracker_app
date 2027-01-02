import 'package:drift/native.dart';
import 'package:expense_tracker_app/app/expense_tracker_app.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/database/app_database.dart'
    hide TransactionSchedule;
import 'package:expense_tracker_app/core/ids/id_generator.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/core/widgets/adaptive_form.dart';
import 'package:expense_tracker_app/features/budgets/presentation/budget_dialog.dart';
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/category_options.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_editor_dialog.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_manager_page.dart';
import 'package:expense_tracker_app/features/schedules/data/local_schedule_repository.dart';
import 'package:expense_tracker_app/features/schedules/domain/transaction_schedule.dart';
import 'package:expense_tracker_app/features/schedules/presentation/confirm_entry_dialog.dart';
import 'package:expense_tracker_app/features/schedules/presentation/due_entries_card.dart';
import 'package:expense_tracker_app/features/schedules/presentation/schedule_editor_dialog.dart';
import 'package:expense_tracker_app/features/schedules/presentation/schedules_page.dart';
import 'package:expense_tracker_app/features/transactions/data/local_transaction_repository.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/presentation/transaction_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_tracker_app/features/profiles/domain/category.dart';

const profile = LocalProfile(
  id: 'a',
  name: 'Personal',
  currencyCode: 'USD',
  currencyScale: 2,
);
const categories = [
  TransactionCategory(
    id: 'groceries',
    name: 'Groceries',
    type: TransactionType.expense,
    iconKey: 'grocery',
    colorArgb: 0xFFA3D3A8,
    defaultBudgetBucket: 'needs',
  ),
];

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
}

void main() {
  final today = DateUtils.dateOnly(DateTime.now());
  final schedule = TransactionSchedule(
    id: 's',
    profileId: 'a',
    name: 'Rent',
    amountMinor: 1250,
    type: TransactionType.expense,
    categoryId: 'groceries',
    startDate: today,
  );
  late AppDatabase db;
  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await LocalProfileRepository(db).create(profile);
    await LocalScheduleRepository(db, UuidV7IdGenerator()).save(schedule);
    await LocalTransactionRepository(db).save(
      FinancialTransaction(
        id: 't',
        profileId: 'a',
        amountMinor: 100,
        type: TransactionType.expense,
        categoryId: 'groceries',
        occurredAt: DateTime.now(),
      ),
    );
  });
  tearDown(() => db.close());

  Future<void> pump(WidgetTester tester, Widget app) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: app,
      ),
    );
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }

  final dashboardForms = <String, (Type, List<Finder>)>{
    'Add transaction': (
      TransactionDialog,
      [find.byKey(const Key('add-transaction'))],
    ),
    'Edit transaction': (
      TransactionDialog,
      [find.byKey(const ValueKey('transaction-amount-t'))],
    ),
    'Budget': (
      BudgetDialog,
      [
        find.byKey(const Key('dashboard-tab-2')),
        find.text('Set monthly budget'),
      ],
    ),
    'Confirm entry from Home': (
      ConfirmEntryDialog,
      [
        find.descendant(
          of: find.byType(DueEntriesCard),
          matching: find.byType(ListTile),
        ),
      ],
    ),
  };
  final otherForms = <String, (Type, Widget, String)>{
    'Category': (
      CategoryEditorDialog,
      const Scaffold(body: CategoryManagerPage(profile: profile)),
      'Add category',
    ),
    'Schedule': (
      ScheduleEditorDialog,
      const SchedulesPage(profile: profile),
      'Add schedule',
    ),
    'Confirm entry from Schedules': (
      ConfirmEntryDialog,
      const SchedulesPage(profile: profile),
      'Confirm',
    ),
  };

  void expectForm(WidgetTester tester, Type form, {required bool sheet}) {
    expect(find.byType(form), findsOneWidget);
    expect(
      find.ancestor(of: find.byType(form), matching: find.byType(BottomSheet)),
      sheet ? findsOneWidget : findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(form),
        matching: find.byType(AlertDialog),
      ),
      sheet ? findsNothing : findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  }

  for (final width in [390.0, 800.0]) {
    void resize(WidgetTester tester) {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    for (final MapEntry(key: name, value: (form, taps))
        in dashboardForms.entries) {
      testWidgets('$name form at $width', (tester) async {
        resize(tester);
        await pump(tester, const ExpenseTrackerApp());
        for (final target in taps) {
          if (target.evaluate().isEmpty) {
            await tester.scrollUntilVisible(
              target,
              200,
              scrollable: find.byType(Scrollable).first,
            );
          }
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await settle(tester);
        }
        expectForm(tester, form, sheet: width < 600);
        // Tapping outside must not discard the input.
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        expect(find.byType(form), findsOneWidget);
        await close(tester);
      });
    }
    for (final MapEntry(key: name, value: (form, page, label))
        in otherForms.entries) {
      testWidgets('$name form at $width', (tester) async {
        resize(tester);
        await pump(
          tester,
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            theme: AppTheme.light,
            home: page,
          ),
        );
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await settle(tester);
        expectForm(tester, form, sheet: width < 600);
        await close(tester);
      });
    }
  }

  for (final (name, form, save) in <(String, Widget, String)>[
    (
      'Transaction',
      const TransactionDialog(profile: profile, categories: categories),
      'Save',
    ),
    ('Budget', BudgetDialog(profileId: 'a', month: today), 'Save budget'),
    ('Category', const CategoryEditorDialog(profile: profile), 'Save category'),
    (
      'Schedule',
      const ScheduleEditorDialog(profile: profile, categories: categories),
      'Save schedule',
    ),
    (
      'Confirm entry',
      ConfirmEntryDialog(profile: profile, schedule: schedule),
      'Post entry',
    ),
  ]) {
    for (final (width, scale) in [(320.0, 2.0), (390.0, 1.0)]) {
      testWidgets('$name sheet with the keyboard at $width / $scale', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pump(
          tester,
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAdaptiveForm<void>(
                  context: context,
                  builder: (_) => form,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        final field = find.byType(TextField).first;
        await tester.ensureVisible(field);
        await tester.tap(field);
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          tester
              .state<EditableTextState>(find.byType(EditableText).first)
              .widget
              .focusNode
              .hasFocus,
          isTrue,
        );
        final button = find.widgetWithText(
          FilledButton,
          save,
          skipOffstage: false,
        );
        // Pinned at normal text sizes; reached by scrolling at large ones.
        if (scale > 1) await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        expect(tester.getRect(button).bottom, lessThanOrEqualTo(500));
        expect(tester.getRect(button).top, greaterThanOrEqualTo(0));
        expect(button.hitTestable(), findsOneWidget);
        await close(tester);
      });
    }
  }

  testWidgets('Category sheet spaces its title and color rows', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(
      tester,
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        theme: AppTheme.light,
        home: const Scaffold(body: CategoryManagerPage(profile: profile)),
      ),
    );
    await tester.tap(find.text('Add category'));
    await settle(tester);

    expect(
      tester.getTopLeft(find.text('New category')).dy -
          tester.getTopLeft(find.byType(BottomSheet)).dy,
      24,
    );
    final swatches = [
      for (final color in CategoryOptions.colors)
        tester.getRect(find.byKey(ValueKey('category-color-$color'))),
    ];
    final secondRow = swatches.firstWhere((r) => r.top > swatches.first.top);
    expect(secondRow.top - swatches.first.bottom, 8);
    await close(tester);
  });

  for (final width in [390.0, 800.0]) {
    testWidgets('Category icons scroll under still fields at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(
        tester,
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          theme: AppTheme.light,
          home: const Scaffold(body: CategoryManagerPage(profile: profile)),
        ),
      );
      await tester.tap(find.text('Add category'));
      await settle(tester);

      final window = find.byKey(const Key('category-icons'));
      final name = find.byType(TextField).first;
      final before = (tester.getRect(name), tester.getRect(window));
      final last = find.byKey(
        ValueKey('category-icon-${CategoryOptions.iconKeys.last}'),
      );
      expect(
        before.$2.height,
        greaterThanOrEqualTo(AdaptiveForm.minFillHeight),
      );
      expect(last.hitTestable(), findsNothing);

      await tester.drag(
        find.descendant(of: window, matching: find.byType(Scrollable)),
        const Offset(0, -5000),
      );
      await tester.pumpAndSettle();
      expect(last.hitTestable(), findsOneWidget);
      expect((tester.getRect(name), tester.getRect(window)), before);
      expect(
        before.$2.bottom,
        lessThanOrEqualTo(tester.getRect(find.text('Save category')).top),
      );
      await close(tester);
    });
  }

  for (final (name, form) in <(String, Widget)>[
    (
      'Transaction',
      const TransactionDialog(profile: profile, categories: categories),
    ),
    ('Budget', BudgetDialog(profileId: 'a', month: today)),
    (
      'Schedule',
      const ScheduleEditorDialog(profile: profile, categories: categories),
    ),
  ]) {
    testWidgets('$name form separates its fields', (tester) async {
      await pump(
        tester,
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          theme: AppTheme.light,
          home: Scaffold(body: form),
        ),
      );
      final fields = find.byType(InputDecorator);
      // The transaction form starts with its type switch.
      final types = find.byType(SegmentedButton<TransactionType>);
      final (first, second) = types.evaluate().isEmpty
          ? (fields.at(0), fields.at(1))
          : (types, fields.at(0));
      expect(tester.getRect(second).top - tester.getRect(first).bottom, 12);
      await close(tester);
    });
  }

  testWidgets('An invalid amount shows a readable message', (tester) async {
    await pump(
      tester,
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        theme: AppTheme.light,
        home: const Scaffold(
          body: TransactionDialog(profile: profile, categories: categories),
        ),
      ),
    );
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(
      find.text(
        'Could not save transaction: '
        'Use a positive number with at most 2 decimal places.',
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).first, '0');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(
      find.text(
        'Could not save transaction: Enter an amount greater than zero.',
      ),
      findsOneWidget,
    );
    await close(tester);
  });
}
