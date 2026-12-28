/// The date a new transaction starts on: [now], or the same day and time in
/// [viewedMonth] when another month is viewed, limited to its last day.
DateTime newTransactionDate(DateTime? viewedMonth, DateTime now) {
  if (viewedMonth == null ||
      (viewedMonth.year == now.year && viewedMonth.month == now.month)) {
    return now;
  }
  final lastDay = DateTime(viewedMonth.year, viewedMonth.month + 1, 0).day;
  return DateTime(
    viewedMonth.year,
    viewedMonth.month,
    now.day < lastDay ? now.day : lastDay,
    now.hour,
    now.minute,
  );
}
