import 'dart:async';

import 'package:drift/native.dart';
import 'package:expense_tracker_app/app/expense_tracker_app.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/core/database/app_database.dart'
    hide TransactionSchedule;
import 'package:expense_tracker_app/core/ids/id_generator.dart';
import 'package:expense_tracker_app/features/profiles/data/local_profile_repository.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/schedules/data/local_schedule_repository.dart';
import 'package:expense_tracker_app/features/schedules/domain/due_reminder.dart';
import 'package:expense_tracker_app/features/schedules/domain/transaction_schedule.dart';
import 'package:expense_tracker_app/features/settings/data/local_settings_repository.dart';
import 'package:expense_tracker_app/features/settings/domain/settings_repository.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/finders.dart';

class FakeNotifications implements ReminderNotifications {
  bool permitted = true;
  bool grants = true;
  int requests = 0;

  /// The phone's list after each replacement, as the reminder titles.
  final replaced = <List<String>>[];
  final controller = StreamController<String>.broadcast();

  List<String> get current => replaced.last;

  @override
  Future<bool> allowed() async => permitted;

  @override
  Future<bool> requestPermission() async {
    requests++;
    return permitted = grants;
  }

  @override
  Future<void> replaceAll(
    List<ReminderNotice> notices, {
    required String channelName,
    required String channelDescription,
  }) async => replaced.add([for (final notice in notices) notice.title]);

  @override
  Stream<String> get taps => controller.stream;
}

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase db;
  late LocalProfileRepository profiles;
  late LocalScheduleRepository schedules;
  late LocalSettingsRepository settings;
  late FakeNotifications phone;

  Future<void> addProfile(String id, String name) => profiles.create(
    LocalProfile(id: id, name: name, currencyCode: 'USD', currencyScale: 2),
  );

  /// Due in two days, so the time of the test run does not matter.
  TransactionSchedule rent(String profileId) {
    final now = DateTime.now();
    return TransactionSchedule(
      id: 'rent',
      profileId: profileId,
      name: 'Rent',
      amountMinor: 100,
      type: TransactionType.expense,
      categoryId: 'housing',
      startDate: DateTime(now.year, now.month, now.day + 2),
      repeatUnit: RepeatUnit.once,
    );
  }

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    profiles = LocalProfileRepository(db);
    schedules = LocalScheduleRepository(db, UuidV7IdGenerator());
    settings = LocalSettingsRepository(db);
    phone = FakeNotifications();
    await addProfile('a', 'Personal');
  });
  tearDown(() => db.close());

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          reminderNotificationsProvider.overrideWithValue(phone),
        ],
        child: const ExpenseTrackerApp(),
      ),
    );
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }

  final toggle = find.byKey(const Key('due-reminders'));
  bool shownOn(WidgetTester tester) =>
      tester.widget<SwitchListTile>(toggle).value;

  Future<void> openSettingsTab(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('dashboard-tab-3')));
    await settle(tester);
    await tester.scrollUntilVisible(
      toggle,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapSwitch(WidgetTester tester) async {
    await tester.tap(toggle);
    await settle(tester);
  }

  testWidgets('the switch asks for permission and fills the phone', (
    tester,
  ) async {
    await tester.runAsync(() => schedules.save(rent('a')));
    phone.permitted = false;
    await open(tester);
    await openSettingsTab(tester);
    expect(shownOn(tester), isFalse);
    expect(phone.replaced, isEmpty);

    await tapSwitch(tester);
    expect(phone.requests, 1);
    expect(shownOn(tester), isTrue);
    expect(phone.current, ['Rent is due today']);

    await tapSwitch(tester);
    expect(shownOn(tester), isFalse);
    expect(phone.current, isEmpty);
    await close(tester);
  });

  testWidgets('the reminders follow the chosen language', (tester) async {
    await tester.runAsync(() async {
      await schedules.save(rent('a'));
      await settings.setDueReminders(true);
    });
    await open(tester);
    expect(phone.current, ['Rent is due today']);

    await tester.runAsync(
      () => settings.setLanguageChoice(LanguageChoice.spanish),
    );
    await settle(tester);
    expect(phone.current, ['Rent vence hoy']);
    await close(tester);
  });

  testWidgets('a refused permission leaves reminders off', (tester) async {
    phone
      ..permitted = false
      ..grants = false;
    await open(tester);
    await openSettingsTab(tester);
    await tapSwitch(tester);
    expect(shownOn(tester), isFalse);
    expect(
      find.text("Allow notifications for this app in your phone's settings."),
      findsOneWidget,
    );
    expect(
      await tester.runAsync(() => settings.watchDueReminders().first),
      isFalse,
    );
    expect(phone.replaced, isEmpty);
    await close(tester);
  });

  testWidgets('blocking notifications shows the switch off after resume', (
    tester,
  ) async {
    await tester.runAsync(() => settings.setDueReminders(true));
    await open(tester);
    await openSettingsTab(tester);
    expect(shownOn(tester), isTrue);
    final before = phone.replaced.length;

    phone.permitted = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(shownOn(tester), isFalse);
    // Resuming also replaces the list, which clears the shown reminders.
    expect(phone.replaced.length, greaterThan(before));
    await close(tester);
  });

  testWidgets('the phone follows schedule changes and profile deletion', (
    tester,
  ) async {
    await tester.runAsync(() => settings.setDueReminders(true));
    await open(tester);
    expect(phone.current, isEmpty);

    Future<void> change(Future<void> Function() action) async {
      await tester.runAsync(action);
      await settle(tester);
    }

    await change(() => schedules.save(rent('a')));
    expect(phone.current, ['Rent is due today']);
    await change(
      () =>
          schedules.setPaused(profileId: 'a', scheduleId: 'rent', paused: true),
    );
    expect(phone.current, isEmpty);
    await change(
      () => schedules.setPaused(
        profileId: 'a',
        scheduleId: 'rent',
        paused: false,
      ),
    );
    expect(phone.current, ['Rent is due today']);
    await change(() => schedules.delete(profileId: 'a', scheduleId: 'rent'));
    expect(phone.current, isEmpty);

    // One write per change: the app's queries must run between two writes.
    await change(() => addProfile('b', 'Household'));
    await change(() => schedules.save(rent('b')));
    expect(phone.current, ['Rent is due today']);
    await change(() => profiles.deletePermanently('b'));
    await change(() => profiles.deletePermanently('a'));
    expect(phone.current, isEmpty);
    await close(tester);
  });

  testWidgets('a tapped reminder opens that profile on Home', (tester) async {
    await tester.runAsync(() async {
      await addProfile('b', 'Household');
      await settings.setActiveProfileId('a');
    });
    await open(tester);
    await openSettingsTab(tester);

    phone.controller.add('b');
    await settle(tester);
    expect(toggle, findsNothing);
    expect(find.text('Household'), findsOneWidget);
    expect(
      await tester.runAsync(() => settings.watchActiveProfileId().first),
      'b',
    );

    // The same profile also returns to Home, and an unknown one is ignored.
    await openSettingsTab(tester);
    phone.controller.add('gone');
    await settle(tester);
    expect(toggle, findsOneWidget);
    phone.controller.add('b');
    await settle(tester);
    expect(toggle, findsNothing);
    await close(tester);
  });

  testWidgets('a tapped reminder leaves an open form alone', (tester) async {
    await tester.runAsync(() async {
      await addProfile('b', 'Household');
      await settings.setActiveProfileId('a');
    });
    await open(tester);
    await tester.tap(find.byKey(const Key('add-transaction')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '12.5');

    phone.controller.add('b');
    await settle(tester);
    expect(find.text('12.5'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('the row fits a narrow screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await open(tester);
    await tester.tap(findTooltip('Settings'));
    await settle(tester);
    await tester.scrollUntilVisible(
      toggle,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Due reminders'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });
}
