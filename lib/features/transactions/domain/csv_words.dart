/// The words of an exported file in one language. An import reads the words of
/// every language, so a file moves between phones and languages.
class CsvWords {
  const CsvWords({
    required this.columns,
    required this.types,
    required this.yes,
    required this.no,
    required this.unusedMoney,
  });

  /// In the order of an exported file.
  final List<String> columns;

  /// In the order of the transaction types.
  final List<String> types;

  /// The first of each is written; the others are also read.
  final List<String> yes;
  final List<String> no;

  /// The name of the automatic savings category.
  final String unusedMoney;
}

const csvLanguages = {
  'en': CsvWords(
    columns: [
      'Date',
      'Time',
      'Type',
      'Category',
      'Amount',
      'Currency',
      'Paid from savings',
      'Notes',
      'ID',
    ],
    types: ['Income', 'Expense', 'Savings'],
    yes: ['Yes'],
    no: ['No'],
    unusedMoney: 'Unused money',
  ),
  'es': CsvWords(
    columns: [
      'Fecha',
      'Hora',
      'Tipo',
      'Categoría',
      'Monto',
      'Moneda',
      'Pagado con ahorros',
      'Notas',
      'ID',
    ],
    types: ['Ingreso', 'Gasto', 'Ahorro'],
    yes: ['Sí', 'Si'],
    no: ['No'],
    unusedMoney: 'Dinero sin usar',
  ),
};

/// The words of [language], English when the app does not speak it.
CsvWords csvWords(String language) =>
    csvLanguages[language] ?? csvLanguages['en']!;

String csvColumnName(String language, int column) =>
    csvWords(language).columns[column];
