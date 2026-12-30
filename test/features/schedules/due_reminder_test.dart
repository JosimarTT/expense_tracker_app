import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/schedules/domain/due_reminder.dart';
import 'package:expense_tracker_app/features/schedules/domain/transaction_schedule.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

const personal = LocalProfile(
  id: 'a',
  name: 'Personal',
  currencyCode: 'USD',
  currencyScale: 2,
);
const household = LocalProfile(
  id: 'b',
  name: 'Household',
  currencyCode: 'USD',
  currencyScale: 2,
);

TransactionSchedule schedule(
  String name,
  DateTime start, {
  RepeatUnit unit = RepeatUnit.once,
  DateTime? end,
  bool automatic = false,
  bool paused = false,
  int nextIndex = 0,
}) => TransactionSchedule(
  id: name,
  profileId: 'a',
  name: name,
  amountMinor: 123456,
  type: TransactionType.expense,
  categoryId: 'housing',
  startDate: start,
  repeatUnit: unit,
  endDate: end,
  automatic: automatic,
  paused: paused,
  nextIndex: nextIndex,
);

void main() {
  final now = DateTime(2026, 3, 10, 8, 59);
  List<DueReminder> of(List<TransactionSchedule> items, {DateTime? at}) =>
      dueReminders(schedules: {personal: items}, now: at ?? now);

  test('one planned entry is announced at 9:00 without its amount', () {
    final reminder = of([schedule('Rent', DateTime(2026, 3, 12))]).single;
    expect(reminder.profileId, 'a');
    expect(reminder.at, DateTime(2026, 3, 12, 9));
    expect(reminder.title, 'Rent is due today');
    expect(reminder.body, 'Open the app to confirm or skip it.');
  });

  test('entries of one day share a reminder, names sorted', () {
    final day = DateTime(2026, 3, 12);
    final reminder = of([
      schedule('rent', day),
      schedule('Gym', day),
      schedule('Internet', day),
    ]).single;
    expect(reminder.title, '3 entries due today');
    expect(reminder.body, 'Gym, Internet, rent');
  });

  test('the profile is named only when there are several', () {
    final day = DateTime(2026, 3, 12);
    final reminders = dueReminders(
      schedules: {
        personal: [schedule('Rent', day)],
        household: [schedule('Gym', day), schedule('Water', day)],
      },
      now: now,
    );
    expect(reminders.map((reminder) => (reminder.profileId, reminder.body)), [
      ('b', 'Household · Gym, Water'),
      ('a', 'Personal · Open the app to confirm or skip it.'),
    ]);
  });

  test('today counts until 9:00 and overdue entries are not repeated', () {
    final items = [
      schedule('Old', DateTime(2026, 3, 9)),
      schedule('Today', DateTime(2026, 3, 10)),
    ];
    expect(of(items).single.title, 'Today is due today');
    expect(of(items, at: DateTime(2026, 3, 10, 9)), isEmpty);
  });

  test('automatic and paused schedules get none', () {
    final day = DateTime(2026, 3, 12);
    expect(
      of([
        schedule('Auto', day, automatic: true),
        schedule('Paused', day, paused: true),
      ]),
      isEmpty,
    );
  });

  test('future dates follow the recurrence to the end date', () {
    final reminders = of([
      // Its first date is already resolved.
      schedule(
        'Rent',
        DateTime(2026, 1, 31),
        unit: RepeatUnit.month,
        end: DateTime(2026, 5, 31),
        nextIndex: 1,
      ),
    ]);
    expect(reminders.map((reminder) => reminder.at), [
      DateTime(2026, 3, 31, 9),
      DateTime(2026, 4, 30, 9),
      DateTime(2026, 5, 31, 9),
    ]);
  });

  test('a resolved one-time entry gets none', () {
    expect(
      of([schedule('Once', DateTime(2026, 3, 12), nextIndex: 1)]),
      isEmpty,
    );
  });

  test('only the soonest $maxReminders are kept', () {
    final reminders = of([
      // Long overdue, so the past dates must not use up the limit.
      schedule('Coffee', DateTime(2025, 1, 1), unit: RepeatUnit.day),
      schedule('Tax', DateTime(2027, 1, 1)),
    ]);
    expect(reminders, hasLength(maxReminders));
    expect(reminders.first.at, DateTime(2026, 3, 10, 9));
    expect(reminders.last.at, DateTime(2026, 5, 8, 9));
  });
}
