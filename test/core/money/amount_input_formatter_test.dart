import 'package:expense_tracker_app/core/money/amount_input_formatter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The text after typing [keys] one at a time.
String type(String keys, {int scale = 2, String separator = '.'}) {
  final formatter = AmountInputFormatter(scale, decimalSeparator: separator);
  var value = TextEditingValue.empty;
  for (final key in keys.split('')) {
    final text = '${value.text}$key';
    value = formatter.formatEditUpdate(
      value,
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      ),
    );
  }
  return value.text;
}

void main() {
  for (final (keys, separator, result) in [
    ('1,000', '.', '1000'),
    ('12,500', '.', '12500'),
    ('1,000,000', '.', '1000000'),
    ('1,000.50', '.', '1000.50'),
    ('1.000', ',', '1000'),
    ('1.000,50', ',', '1000,50'),
    // The decimal key, and either key up to the currency's decimals.
    ('1.000', '.', '1.00'),
    ('1,000', ',', '1,00'),
    ('12,50', '.', '12.50'),
    ('12.50', ',', '12,50'),
    ('0,500', '.', '0.50'),
  ]) {
    test('Typing $keys with a "$separator" decimal gives $result', () {
      expect(type(keys, separator: separator), result);
    });
  }

  test('Grouping is dropped without decimals', () {
    expect(type('1,000', scale: 0), '1000');
  });

  test('With three decimals the region tells grouping from decimals', () {
    expect(type('1,000', scale: 3), '1000');
    expect(type('1.500', scale: 3), '1.500');
    expect(type('1.000', scale: 3, separator: ','), '1000');
    expect(type('1,500', scale: 3, separator: ','), '1,500');
    TextEditingValue paste(String text) => AmountInputFormatter(
      3,
      decimalSeparator: '.',
    ).formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text));
    expect(paste('1,234.567').text, '1234.567');
    expect(paste('1,25').text, '');
  });

  test('Pasted grouping is read, but not with a decimal part', () {
    TextEditingValue paste(String text) => AmountInputFormatter(
      2,
      decimalSeparator: '.',
    ).formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text));
    expect(paste('1,000').text, '1000');
    expect(paste('1,234.56').text, '');
  });

  for (final (keys, result) in [
    // Arabic, Persian, Devanagari, Bengali and Myanmar digits.
    ('١٢٫٥٠', '12.50'),
    ('۱۲٫۵۰', '12.50'),
    ('१२.५०', '12.50'),
    ('১২.৫০', '12.50'),
    ('၁၂.၅၀', '12.50'),
    ('٠١٢٣٤٥٦٧٨٩', '0123456789'),
    ('١٬٠٠٠', '1000'),
  ]) {
    test('Typing $keys gives $result', () => expect(type(keys), result));
  }

  test('The Arabic separators keep their meaning with three decimals', () {
    expect(type('١٫٥٠٠', scale: 3, separator: ','), '1,500');
    expect(type('١٬٠٠٠', scale: 3), '1000');
  });

  test('A local digit typed in the middle keeps the cursor', () {
    const selection = TextSelection.collapsed(offset: 2);
    final value = AmountInputFormatter(2, decimalSeparator: '.')
        .formatEditUpdate(
          const TextEditingValue(text: '13'),
          const TextEditingValue(text: '1٢3', selection: selection),
        );
    expect(value, const TextEditingValue(text: '123', selection: selection));
  });

  for (final scale in [0, 2, 3]) {
    group('Amount input with $scale decimal places', () {
      late AmountInputFormatter formatter;
      setUp(
        () => formatter = AmountInputFormatter(scale, decimalSeparator: '.'),
      );

      for (final input in ['', '0', '1234567890123456789']) {
        test('Accepts "$input"', () {
          final value = TextEditingValue(text: input);
          expect(
            formatter.formatEditUpdate(TextEditingValue.empty, value),
            value,
          );
        });
      }

      for (final input in [
        'abc',
        '12a',
        '-12',
        '+12',
        '1,2,5',
        '1 000',
        '1e3',
        '\$12',
        '1\n',
      ]) {
        test('Rejects "$input" without changing the previous value', () {
          const previous = TextEditingValue(
            text: '12',
            selection: TextSelection.collapsed(offset: 1),
          );
          expect(
            formatter.formatEditUpdate(previous, TextEditingValue(text: input)),
            previous,
          );
        });
      }

      test('Enforces currency precision and a single decimal separator', () {
        for (final input in [
          '12.',
          '12.0',
          '12.50',
          '12.500',
          '12.5000',
          '12..5',
        ]) {
          const previous = TextEditingValue(text: '12');
          final next = TextEditingValue(text: input);
          final valid =
              scale > 0 &&
              input.split('.').length == 2 &&
              input.split('.').last.length <= scale;
          expect(
            formatter.formatEditUpdate(previous, next),
            valid ? next : previous,
          );
        }
      });

      test('Turns a dot into a decimal comma and keeps the cursor', () {
        final comma = AmountInputFormatter(scale, decimalSeparator: ',');
        const previous = TextEditingValue(text: '125');
        const selection = TextSelection.collapsed(offset: 2);
        for (final input in ['1.25', '1,25']) {
          expect(
            comma.formatEditUpdate(
              previous,
              TextEditingValue(text: input, selection: selection),
            ),
            // With three decimals a dot is this region's grouping.
            scale == 0 || (scale == 3 && input == '1.25')
                ? previous
                : const TextEditingValue(text: '1,25', selection: selection),
          );
        }
      });

      test('Turns a decimal comma into a dot and keeps the cursor', () {
        const previous = TextEditingValue(text: '125');
        const selection = TextSelection.collapsed(offset: 2);
        expect(
          formatter.formatEditUpdate(
            previous,
            const TextEditingValue(text: '1,25', selection: selection),
          ),
          scale == 2
              ? const TextEditingValue(text: '1.25', selection: selection)
              : previous,
        );
      });

      test('Preserves selection when replacing and deleting digits', () {
        const previous = TextEditingValue(text: '1234');
        const next = TextEditingValue(
          text: '134',
          selection: TextSelection.collapsed(offset: 1),
        );
        expect(formatter.formatEditUpdate(previous, next), next);
      });
    });
  }
}
