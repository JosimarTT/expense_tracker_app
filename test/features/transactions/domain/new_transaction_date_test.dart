import 'package:expense_tracker_app/features/transactions/domain/new_transaction_date.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 10, 31, 14, 5);

  test('Keeps now without a viewed month or in the current one', () {
    expect(newTransactionDate(null, now), now);
    expect(newTransactionDate(DateTime(2026, 10), now), now);
  });

  test('Takes the same day and time in another month', () {
    expect(
      newTransactionDate(DateTime(2025, 10), DateTime(2026, 10, 14, 9, 30)),
      DateTime(2025, 10, 14, 9, 30),
    );
  });

  test('Stops at the last day of a shorter month', () {
    for (final (month, day) in [
      (DateTime(2026, 9), 30),
      (DateTime(2026, 2), 28),
      (DateTime(2028, 2), 29),
    ]) {
      expect(
        newTransactionDate(month, now),
        DateTime(month.year, month.month, day, 14, 5),
      );
    }
  });
}
