import 'package:flutter/services.dart';

/// Limits input to a decimal with at most `scale` places. A typed comma or dot
/// becomes [decimalSeparator], because a keypad may only offer the other one.
class AmountInputFormatter extends TextInputFormatter {
  AmountInputFormatter(int scale, {required this.decimalSeparator})
    : assert(scale >= 0 && scale <= 4),
      _pattern = RegExp(
        scale == 0 ? r'^[0-9]*$' : '^[0-9]*(\\.[0-9]{0,$scale})?\$',
      );

  final String decimalSeparator;
  final RegExp _pattern;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll(',', '.');
    if (!_pattern.hasMatch(text)) return oldValue;
    return newValue.copyWith(text: text.replaceAll('.', decimalSeparator));
  }
}
