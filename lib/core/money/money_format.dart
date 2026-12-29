import 'package:intl/intl.dart';

// intl has no es_PE number data; its Latin American data matches Peru. It has
// none at all for some device languages, such as ast or yue, and would throw.
String _numberLocale(String? locale) {
  final requested = Intl.canonicalizedLocale(locale ?? Intl.getCurrentLocale());
  return Intl.verifiedLocale(
    requested == 'es_PE' ? 'es_419' : requested,
    NumberFormat.localeExists,
    onFailure: (_) => 'en_US',
  )!;
}

/// The decimal separator for editable amounts: a comma where [locale] uses one,
/// otherwise a dot. Input supports no other separators.
String inputDecimalSeparator(String locale) =>
    NumberFormat.decimalPattern(_numberLocale(locale)).symbols.DECIMAL_SEP ==
        ','
    ? ','
    : '.';

String formatMoney(
  int minor,
  String currencyCode,
  int scale, {
  String? locale,
}) {
  if (scale < 0 || scale > 4) {
    throw ArgumentError.value(scale, 'scale', 'Must be 0-4.');
  }
  final numberLocale = _numberLocale(locale);
  var factor = 1;
  for (var index = 0; index < scale; index++) {
    factor *= 10;
  }
  final decimal = NumberFormat.decimalPattern(numberLocale);
  final whole = decimal.format(minor.abs() ~/ factor);
  final fraction = scale == 0
      ? ''
      : '${decimal.symbols.DECIMAL_SEP}'
            '${NumberFormat('0' * scale, numberLocale).format(minor.abs() % factor)}';
  final currency = NumberFormat.simpleCurrency(
    locale: numberLocale,
    name: currencyCode,
    decimalDigits: scale,
  );
  final placeholder = NumberFormat.decimalPatternDigits(
    locale: numberLocale,
    decimalDigits: scale,
  ).format(1);
  // Apply locale currency affixes without passing the full amount through double.
  return currency
      .format(minor < 0 ? -1 : 1)
      .replaceFirst(placeholder, '$whole$fraction');
}
