import 'package:expense_tracker_app/core/errors/error_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (error, expected) in <(Object, String)>[
    (StateError('Closed.'), 'Closed.'),
    (ArgumentError('Name is required.'), 'Name is required.'),
    (ArgumentError.value(0, 'amountMinor', 'Too small.'), 'Too small.'),
    (const FormatException('Not a number.'), 'Not a number.'),
    (ArgumentError(), 'Please try again.'),
    (Exception('SqliteException(787): FOREIGN KEY'), 'Please try again.'),
  ]) {
    test('Shows "$expected" for ${error.runtimeType}', () {
      expect(errorMessage(error), expected);
    });
  }
}
