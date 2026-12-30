import '../../profiles/domain/profile.dart';
import 'transaction_schedule.dart';

/// The hour of the due day, in local time, at which a reminder is shown.
const reminderHour = 9;

/// iOS keeps at most 64 pending notifications.
const maxReminders = 60;

/// One notification for a profile's planned entries due on one day.
class DueReminder {
  const DueReminder({
    required this.profileId,
    required this.at,
    required this.title,
    required this.body,
  });

  final String profileId;

  /// Local time.
  final DateTime at;
  final String title;
  final String body;
}

/// The next reminders after [now] for the planned schedules of every profile,
/// soonest first. Amounts are left out: they could show on a lock screen.
List<DueReminder> dueReminders({
  required Map<LocalProfile, List<TransactionSchedule>> schedules,
  required DateTime now,
}) {
  DateTime remindAt(DateTime date) =>
      DateTime(date.year, date.month, date.day, reminderHour);

  final days = <(DateTime, LocalProfile), List<String>>{};
  for (final MapEntry(key: profile, value: items) in schedules.entries) {
    for (final schedule in items) {
      if (schedule.automatic || schedule.paused) continue;
      final dates = schedule.upcomingDates
          .map(remindAt)
          .where((at) => at.isAfter(now))
          .take(maxReminders);
      for (final at in dates) {
        days.putIfAbsent((at, profile), () => []).add(schedule.name);
      }
    }
  }
  final keys = days.keys.toList()
    ..sort((a, b) {
      final byTime = a.$1.compareTo(b.$1);
      if (byTime != 0) return byTime;
      final byName = a.$2.name.toLowerCase().compareTo(b.$2.name.toLowerCase());
      return byName != 0 ? byName : a.$2.id.compareTo(b.$2.id);
    });
  return [
    for (final key in keys.take(maxReminders))
      _reminder(
        profile: key.$2,
        at: key.$1,
        names: days[key]!
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())),
        showProfile: schedules.length > 1,
      ),
  ];
}

DueReminder _reminder({
  required LocalProfile profile,
  required DateTime at,
  required List<String> names,
  required bool showProfile,
}) {
  final single = names.length == 1;
  final body = single
      ? 'Open the app to confirm or skip it.'
      : names.join(', ');
  return DueReminder(
    profileId: profile.id,
    at: at,
    title: single
        ? '${names.single} is due today'
        : '${names.length} entries due today',
    body: showProfile ? '${profile.name} · $body' : body,
  );
}

/// The phone's notifications for due entries.
abstract interface class ReminderNotifications {
  /// Whether the phone lets the app show notifications.
  Future<bool> allowed();

  /// Asks for permission if the phone still can; true when granted.
  Future<bool> requestPermission();

  /// Removes every reminder, shown or pending, then schedules [reminders].
  Future<void> replaceAll(List<DueReminder> reminders);

  /// The profile ID of each tapped reminder, one that launched the app included.
  Stream<String> get taps;
}
