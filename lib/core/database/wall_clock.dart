/// `transactions.occurred_at` holds the local date and time the user saw,
/// encoded as if it were UTC, so entries keep their day in every timezone.
/// Metadata such as `updated_at` holds real UTC instants instead.
int toWallClockMillis(DateTime date) {
  final local = date.toLocal();
  return DateTime.utc(
    local.year,
    local.month,
    local.day,
    local.hour,
    local.minute,
    local.second,
    local.millisecond,
  ).millisecondsSinceEpoch;
}

DateTime fromWallClockMillis(int millis) {
  final stored = DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
  return DateTime(
    stored.year,
    stored.month,
    stored.day,
    stored.hour,
    stored.minute,
    stored.second,
    stored.millisecond,
  ).toUtc();
}
