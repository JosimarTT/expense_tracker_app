import 'package:flutter/services.dart';

import 'latin_digits.dart';

/// Limits input to a decimal with at most `scale` places. Local digits and
/// Arabic separators are read as their Latin forms. A typed comma or dot
/// becomes [decimalSeparator], because a keypad may only offer the other one.
/// If the one typed is the region's grouping character and more digits follow
/// than `scale` allows, it was meant as grouping and is dropped, so "1,000" is
/// a thousand rather than 1.00. With three decimals the digits cannot tell, so
/// the region decides: its grouping character is never a decimal.
///
/// It remembers what was typed, so a field must keep one instance.
class AmountInputFormatter extends TextInputFormatter {
  AmountInputFormatter(this.scale, {required this.decimalSeparator})
    : assert(scale >= 0 && scale <= 4),
      _pattern = RegExp(
        scale == 0 ? r'^[0-9]*$' : '^[0-9]*(\\.[0-9]{0,$scale})?\$',
      );

  final int scale;
  final String decimalSeparator;
  final RegExp _pattern;

  /// Whether the separator in the field was typed as the grouping character.
  bool _typedGrouping = false;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final grouping = decimalSeparator == ',' ? '.' : ',';
    // U+066B and U+066C are the Arabic decimal and grouping separators.
    newValue = newValue.copyWith(
      text: latinDigits(newValue.text)
          .replaceAll('\u066B', decimalSeparator)
          .replaceAll('\u066C', grouping),
    );
    if (scale >= 3 && newValue.text.contains(grouping)) {
      return _withoutGrouping(oldValue, newValue, grouping);
    }
    final text = newValue.text.replaceAll(',', '.');
    if (!text.contains('.')) {
      _typedGrouping = false;
    } else if (!oldValue.text.contains(decimalSeparator)) {
      _typedGrouping = newValue.text.contains(grouping);
    }
    if (!_pattern.hasMatch(text)) return _ungrouped(newValue, text) ?? oldValue;
    return newValue.copyWith(text: text.replaceAll('.', decimalSeparator));
  }

  /// Ignores a typed [grouping] character, and drops it from pasted text that
  /// is grouped in threes.
  TextEditingValue _withoutGrouping(
    TextEditingValue oldValue,
    TextEditingValue newValue,
    String grouping,
  ) {
    final typed = newValue.text.length == oldValue.text.length + 1;
    final mark = RegExp.escape(grouping);
    final decimal = RegExp.escape(decimalSeparator);
    final grouped = RegExp(
      '^[0-9]{1,3}($mark[0-9]{3})+($decimal[0-9]{0,$scale})?\$',
    );
    if (typed || !grouped.hasMatch(newValue.text)) return oldValue;
    final text = newValue.text.replaceAll(grouping, '');
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// [text] without its separator, or null unless that separator was grouping.
  TextEditingValue? _ungrouped(TextEditingValue newValue, String text) {
    final parts = text.split('.');
    // Without decimals the separator is never taken, so the digits just follow.
    // Nothing is grouped after a leading zero.
    if (!_typedGrouping ||
        scale == 0 ||
        parts.length != 2 ||
        parts.first.startsWith('0')) {
      return null;
    }
    final joined = parts.join();
    if (!_pattern.hasMatch(joined)) return null;
    _typedGrouping = false;
    final cursor = newValue.selection.baseOffset;
    return TextEditingValue(
      text: joined,
      selection: TextSelection.collapsed(
        offset: cursor > parts.first.length ? cursor - 1 : joined.length,
      ),
    );
  }
}
