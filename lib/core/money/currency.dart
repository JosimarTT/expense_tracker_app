class Currency {
  const Currency(this.code, this.name, this.scale, this.searchAliases);

  final String code;
  final String name;
  final int scale;
  final String searchAliases;

  /// Ignores case and accents; [searchAliases] holds the Spanish names.
  bool matches(String query) =>
      _plain('$code $name $searchAliases').contains(_plain(query.trim()));

  static String _plain(String text) {
    var plain = text.toLowerCase();
    for (final (accented, letter) in const [
      ('á', 'a'),
      ('é', 'e'),
      ('í', 'i'),
      ('ó', 'o'),
      ('ú', 'u'),
    ]) {
      plain = plain.replaceAll(accented, letter);
    }
    return plain;
  }

  static const supported = [
    Currency('ARS', 'Argentine peso', 2, 'Argentina Peso argentino Argentina'),
    Currency(
      'AUD',
      'Australian dollar',
      2,
      'Australia Dólar australiano Australia',
    ),
    Currency('BHD', 'Bahraini dinar', 3, 'Bahrain Dinar bareiní Baréin'),
    Currency('BRL', 'Brazilian real', 2, 'Brazil Brasil Real brasileño Brasil'),
    Currency('CAD', 'Canadian dollar', 2, 'Canada Dólar canadiense Canadá'),
    Currency('CHF', 'Swiss franc', 2, 'Switzerland Franco suizo Suiza'),
    Currency('CLP', 'Chilean peso', 0, 'Chile Peso chileno Chile'),
    Currency('CNY', 'Chinese yuan', 2, 'China renminbi Yuan chino China'),
    Currency('COP', 'Colombian peso', 2, 'Colombia Peso colombiano Colombia'),
    Currency('EUR', 'Euro', 2, 'Eurozone Europe Euro Europa eurozona'),
    Currency(
      'GBP',
      'British pound',
      2,
      'United Kingdom UK Britain Libra esterlina Reino Unido',
    ),
    Currency('INR', 'Indian rupee', 2, 'India Rupia india India'),
    Currency('JPY', 'Japanese yen', 0, 'Japan Yen japonés Japón'),
    Currency(
      'KRW',
      'South Korean won',
      0,
      'South Korea Won surcoreano Corea del Sur',
    ),
    Currency('KWD', 'Kuwaiti dinar', 3, 'Kuwait Dinar kuwaití Kuwait'),
    Currency('MXN', 'Mexican peso', 2, 'Mexico Peso mexicano México'),
    Currency('PEN', 'Peruvian sol', 2, 'Peru soles Sol peruano Perú soles'),
    Currency(
      'USD',
      'US dollar',
      2,
      'United States USA Dólar estadounidense Estados Unidos EE. UU.',
    ),
  ];

  static Currency fromCode(String code) => supported.firstWhere(
    (currency) => currency.code == code,
    orElse: () => throw ArgumentError.value(
      code,
      'currencyCode',
      'Unsupported currency.',
    ),
  );
}
