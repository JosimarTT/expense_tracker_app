import '../../transactions/domain/financial_transaction.dart';

enum RepeatUnit { once, day, week, month, year }

DateTime calendarDate(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

class TransactionSchedule {
  TransactionSchedule({
    required this.id,
    required this.profileId,
    required this.name,
    required this.amountMinor,
    required this.type,
    required this.categoryId,
    required DateTime startDate,
    this.notes = '',
    this.automatic = false,
    this.repeatUnit = RepeatUnit.month,
    this.interval = 1,
    DateTime? endDate,
    this.nextIndex = 0,
    this.paused = false,
  }) : startDate = calendarDate(startDate),
       endDate = endDate == null ? null : calendarDate(endDate) {
    if (id.trim().isEmpty ||
        profileId.trim().isEmpty ||
        name.trim().isEmpty ||
        categoryId.trim().isEmpty) {
      throw ArgumentError('Schedule name and identifiers are required.');
    }
    if (amountMinor <= 0 || interval < 1 || interval > 999 || nextIndex < 0) {
      throw ArgumentError(
        'Enter a positive amount and an interval from 1 to 999.',
      );
    }
    if (this.endDate != null && this.endDate!.isBefore(this.startDate)) {
      throw ArgumentError('End date cannot be before the first date.');
    }
    if (this.startDate.year < 1900 ||
        this.startDate.year > 2200 ||
        (this.endDate != null && this.endDate!.year > 2200)) {
      throw ArgumentError('Schedule dates must be between 1900 and 2200.');
    }
  }

  final String id;
  final String profileId;
  final String name;
  final int amountMinor;
  final TransactionType type;
  final String categoryId;
  final String notes;
  final DateTime startDate;
  final DateTime? endDate;
  final bool automatic;
  final RepeatUnit repeatUnit;
  final int interval;
  final int nextIndex;
  final bool paused;

  DateTime occurrence(int index) {
    if (index < 0) throw ArgumentError.value(index, 'index');
    final steps = index * interval;
    switch (repeatUnit) {
      case RepeatUnit.once:
        return startDate;
      case RepeatUnit.day:
        return startDate.add(Duration(days: steps));
      case RepeatUnit.week:
        return startDate.add(Duration(days: steps * 7));
      case RepeatUnit.month:
      case RepeatUnit.year:
        final month = DateTime.utc(
          startDate.year,
          startDate.month + steps * (repeatUnit == RepeatUnit.year ? 12 : 1),
        );
        final lastDay = DateTime.utc(month.year, month.month + 1, 0).day;
        return DateTime.utc(
          month.year,
          month.month,
          startDate.day > lastDay ? lastDay : startDate.day,
        );
    }
  }

  DateTime? get nextDate => _dateAt(nextIndex);

  /// Every unresolved date from [nextDate] on, in order. It can be very long, so
  /// take only as many as needed.
  Iterable<DateTime> get upcomingDates sync* {
    for (var index = nextIndex; ; index++) {
      final date = _dateAt(index);
      if (date == null) return;
      yield date;
    }
  }

  /// The date of [index], or null past the last occurrence.
  DateTime? _dateAt(int index) {
    if (repeatUnit == RepeatUnit.once && index > 0) return null;
    final date = occurrence(index);
    if (date.year > 2200 || (endDate != null && date.isAfter(endDate!))) {
      return null;
    }
    return date;
  }

  /// Unresolved occurrences before today, including those of a paused schedule.
  int missedBefore(DateTime now) {
    final today = calendarDate(now);
    var count = 0;
    var index = nextIndex;
    while (repeatUnit != RepeatUnit.once || index == 0) {
      final date = occurrence(index++);
      if (!date.isBefore(today) ||
          (endDate != null && date.isAfter(endDate!))) {
        break;
      }
      count++;
    }
    return count;
  }

  bool isDue(DateTime now) =>
      !paused && nextDate != null && !nextDate!.isAfter(calendarDate(now));

  /// Occurrences waiting to be posted, including one due today.
  int dueCount(DateTime now) =>
      isDue(now) ? missedBefore(DateTime(now.year, now.month, now.day + 1)) : 0;
}

abstract interface class ScheduleRepository {
  Stream<List<TransactionSchedule>> watchSchedules(String profileId);
  Future<void> save(TransactionSchedule schedule);
  Future<void> postDueAutomatic(String profileId, DateTime now);

  /// Posts or skips one due occurrence. [amountMinor] replaces the scheduled
  /// amount for this occurrence only.
  Future<void> postOrSkip({
    required String profileId,
    required String scheduleId,
    required int expectedIndex,
    required DateTime now,
    required bool skip,
    int? amountMinor,
  });

  /// Posts or skips every due occurrence of the listed schedules, or none if
  /// one fails. [expectedIndexes] holds each schedule's next index by its ID.
  Future<void> postOrSkipAllDue({
    required String profileId,
    required Map<String, int> expectedIndexes,
    required DateTime now,
    required bool skip,
  });

  /// When resuming, [skipBefore] logs every occurrence before that calendar day
  /// as skipped.
  Future<void> setPaused({
    required String profileId,
    required String scheduleId,
    required bool paused,
    DateTime? skipBefore,
  });
  Future<void> delete({required String profileId, required String scheduleId});
}
