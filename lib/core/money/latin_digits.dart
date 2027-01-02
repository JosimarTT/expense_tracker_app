import 'package:flutter/services.dart';

// The zeros of the digits intl can display besides 0-9: Arabic, Persian,
// Devanagari, Bengali and Myanmar.
const _zeros = [0x0660, 0x06F0, 0x0966, 0x09E6, 0x1040];

/// [text] with local digits written as 0-9, one character for each, so cursor
/// positions still hold.
String latinDigits(String text) => String.fromCharCodes(
  text.codeUnits.map((unit) {
    for (final zero in _zeros) {
      if (unit >= zero && unit <= zero + 9) return 0x30 + unit - zero;
    }
    return unit;
  }),
);

/// Writes typed local digits as 0-9, for whole-number fields.
class LatinDigitsFormatter extends TextInputFormatter {
  const LatinDigitsFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: latinDigits(newValue.text));
}
