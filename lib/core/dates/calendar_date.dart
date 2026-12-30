/// The calendar day of [date], at midnight UTC so that day arithmetic ignores
/// clock changes.
DateTime calendarDate(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

/// A calendar day as `YYYY-MM-DD`.
String calendarDateText(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
