import '../../../core/money/decimal_input.dart';
import '../../profiles/domain/category.dart';
import 'financial_transaction.dart';

/// The columns of an exported file. An import needs all of them, in any order.
const _columns = [
  'Date',
  'Time',
  'Type',
  'Category',
  'Amount',
  'Currency',
  'Paid from savings',
  'Notes',
  'ID',
];

/// [transactions] as the text of a CSV file, for spreadsheets and a later
/// import. A comma [decimalSeparator] separates the columns with semicolons, as
/// spreadsheets in those regions expect.
String transactionsCsv(
  Iterable<FinancialTransaction> transactions, {
  required Iterable<TransactionCategory> categories,
  required String currencyCode,
  required int currencyScale,
  required String decimalSeparator,
}) {
  final delimiter = decimalSeparator == ',' ? ';' : ',';
  final names = {for (final category in categories) category.id: category.name};
  final needsQuotes = RegExp('["\t\r\n$delimiter]');
  String line(List<String> fields) =>
      '${fields.map((field) => field.contains(needsQuotes) ? '"${field.replaceAll('"', '""')}"' : field).join(delimiter)}\r\n';
  String pad(int value, [int width = 2]) =>
      value.toString().padLeft(width, '0');

  // The byte order mark makes Excel read the file as UTF-8.
  final csv = StringBuffer('\uFEFF')..write(line(_columns));
  for (final transaction in transactions) {
    final date = transaction.occurredAt.toLocal();
    csv.write(
      line([
        '${pad(date.year, 4)}-${pad(date.month)}-${pad(date.day)}',
        '${pad(date.hour)}:${pad(date.minute)}',
        transaction.type.label,
        _asText(names[transaction.categoryId] ?? transaction.categoryId),
        formatScaledDecimal(
          transaction.amountMinor,
          currencyScale,
          decimalSeparator: decimalSeparator,
        ),
        currencyCode,
        transaction.paidFromSavings ? 'Yes' : 'No',
        _asText(transaction.notes),
        transaction.id,
      ]),
    );
  }
  return csv.toString();
}

/// [text] with a tab before it if a spreadsheet would run it as a formula.
/// An import trims the tab off again.
String _asText(String text) =>
    text.startsWith(RegExp('[=+\\-@＝＋－＠]')) ? '\t$text' : text;

/// One transaction of an imported file.
class CsvTransaction {
  const CsvTransaction({
    required this.id,
    required this.occurredAt,
    required this.type,
    required this.categoryName,
    required this.amountMinor,
    required this.paidFromSavings,
    required this.notes,
  });

  /// Null for a row typed without one.
  final String? id;

  /// Local time, to the minute or the second the file gives.
  final DateTime occurredAt;
  final TransactionType type;
  final String categoryName;
  final int amountMinor;
  final bool paidFromSavings;
  final String notes;
}

/// A date of a file that reads differently by day and month order.
class AmbiguousDate {
  const AmbiguousDate({
    required this.text,
    required this.dayFirst,
    required this.monthFirst,
  });

  final String text;
  final DateTime dayFirst;
  final DateTime monthFirst;
}

class TransactionCsv {
  const TransactionCsv({
    required this.rows,
    required this.unusedMoneyRows,
    required this.ambiguousDate,
  });

  final List<CsvTransaction> rows;

  /// Automatic savings, which the app calculates and so does not read.
  final int unusedMoneyRows;

  /// Null when the file settles the order of day and month.
  final AmbiguousDate? ambiguousDate;
}

/// Reads an export, also after a spreadsheet saved it again. [dayFirst] applies
/// only when no date of the file settles the order of day and month.
///
/// Throws a [FormatException] if any row cannot be read exactly: an import
/// that replaces must not take an unread row for a removed one.
TransactionCsv parseTransactionsCsv(
  String text, {
  required String currencyCode,
  required int currencyScale,
  required bool dayFirst,
}) {
  final body = text.startsWith('\uFEFF') ? text.substring(1) : text;
  final headerEnd = body.indexOf('\n');
  final header = headerEnd < 0 ? body : body.substring(0, headerEnd);
  final delimiter =
      ';'.allMatches(header).length > ','.allMatches(header).length ? ';' : ',';
  final records = _records(body, delimiter);

  final names = records.isEmpty
      ? const <String>[]
      : [for (final name in records.first) name.trim().toLowerCase()];
  final columns = {
    for (final column in _columns) column: names.indexOf(column.toLowerCase()),
  };
  final missing = [
    for (final MapEntry(:key, :value) in columns.entries)
      if (value < 0) key,
  ];
  if (missing.isNotEmpty) {
    throw FormatException(
      'The file is missing these columns: ${missing.join(', ')}.',
    );
  }

  // Spreadsheet row numbers, from 1 for the header.
  final data = <(int, String Function(String))>[];
  for (var index = 1; index < records.length; index++) {
    final record = records[index];
    if (record.every((field) => field.trim().isEmpty)) continue;
    data.add((
      index + 1,
      (column) =>
          columns[column]! < record.length ? record[columns[column]!] : '',
    ));
  }

  bool isUnusedMoney(String Function(String) field) =>
      field('Type').trim().toLowerCase() == 'savings' &&
      field('Category').trim().toLowerCase() == 'unused money';

  // The order every unambiguous date requires.
  bool? required;
  AmbiguousDate? ambiguous;
  for (final (_, field) in data) {
    if (isUnusedMoney(field)) continue;
    final date = _Date.parse(field('Date'));
    if (date == null) continue;
    final byDay = date.read(dayFirst: true);
    final byMonth = date.read(dayFirst: false);
    if (byDay != null && byMonth == null) required ??= true;
    if (byMonth != null && byDay == null) required ??= false;
    if (byDay != null && byMonth != null && byDay != byMonth) {
      ambiguous ??= AmbiguousDate(
        text: field('Date').trim(),
        dayFirst: byDay,
        monthFirst: byMonth,
      );
    }
  }
  final order = required ?? dayFirst;

  final rows = <CsvTransaction>[];
  final ids = <String>{};
  var unusedMoneyRows = 0;
  String? firstProblem;
  var problems = 0;
  for (final (number, field) in data) {
    if (isUnusedMoney(field)) {
      unusedMoneyRows++;
      continue;
    }
    try {
      final row = _transaction(
        field,
        currencyCode: currencyCode,
        currencyScale: currencyScale,
        delimiter: delimiter,
        dayFirst: order,
      );
      if (row.id case final id? when !ids.add(id)) {
        throw const FormatException('This ID is used by an earlier row.');
      }
      rows.add(row);
    } on FormatException catch (error) {
      firstProblem ??= 'Row $number: ${error.message}';
      problems++;
    }
  }
  if (firstProblem != null) {
    final more = problems - 1;
    throw FormatException(
      more == 0
          ? firstProblem
          : '$firstProblem $more more row${more == 1 ? ' has' : 's have'} '
                'problems.',
    );
  }
  return TransactionCsv(
    rows: rows,
    unusedMoneyRows: unusedMoneyRows,
    ambiguousDate: required == null ? ambiguous : null,
  );
}

CsvTransaction _transaction(
  String Function(String) field, {
  required String currencyCode,
  required int currencyScale,
  required String delimiter,
  required bool dayFirst,
}) {
  final date = _Date.parse(field('Date'))?.read(dayFirst: dayFirst);
  if (date == null) {
    throw FormatException(
      'The date "${field('Date').trim()}" cannot be read. Use YYYY-MM-DD.',
    );
  }
  final (hour, minute, second) = _time(field('Time'));
  final typeText = field('Type').trim().toLowerCase();
  final type = TransactionType.values
      .where((type) => type.label.toLowerCase() == typeText)
      .firstOrNull;
  if (type == null) {
    throw const FormatException('The type must be Income, Expense or Savings.');
  }
  final categoryName = field('Category').trim();
  if (categoryName.isEmpty) {
    throw const FormatException('The category is empty.');
  }
  if (field('Currency').trim().toUpperCase() != currencyCode) {
    throw FormatException('The currency must be $currencyCode.');
  }
  final paid = field('Paid from savings').trim().toLowerCase();
  if (paid != 'yes' && paid != 'no') {
    throw const FormatException('"Paid from savings" must be Yes or No.');
  }
  if (paid == 'yes' && type != TransactionType.expense) {
    throw const FormatException('Only an expense can be paid from savings.');
  }
  final id = field('ID').trim();
  return CsvTransaction(
    id: id.isEmpty ? null : id,
    occurredAt: DateTime(date.year, date.month, date.day, hour, minute, second),
    type: type,
    categoryName: categoryName,
    amountMinor: _amount(field('Amount'), currencyScale, delimiter),
    paidFromSavings: paid == 'yes',
    notes: field('Notes').trim(),
  );
}

int _amount(String text, int scale, String delimiter) {
  // With three places, the other separator could as well mean thousands.
  final grouping = delimiter == ';' ? '.' : ',';
  var amount = 0;
  if (scale < 3 || !text.contains(grouping)) {
    try {
      amount = parseScaledDecimal(text, scale);
    } on FormatException {
      // Reported below, with the text of the file.
    }
  }
  if (amount <= 0) {
    throw FormatException(
      'The amount "${text.trim()}" cannot be read. Use a number above zero '
      'without grouping, with at most $scale decimal places.',
    );
  }
  return amount;
}

(int, int, int) _time(String text) {
  final match = RegExp(
    r'^(\d{1,2}):(\d{2})(?::(\d{2}))?(?:\s*([ap])\.?\s*m\.?)?$',
    caseSensitive: false,
  ).firstMatch(text.trim());
  if (match != null) {
    var hour = int.parse(match[1]!);
    final minute = int.parse(match[2]!);
    final second = int.parse(match[3] ?? '0');
    final half = match[4]?.toLowerCase();
    final valid = half == null ? hour < 24 : hour >= 1 && hour <= 12;
    if (half != null) hour = hour % 12 + (half == 'p' ? 12 : 0);
    if (valid && minute < 60 && second < 60) return (hour, minute, second);
  }
  throw FormatException('The time "${text.trim()}" cannot be read. Use HH:MM.');
}

/// The numbers of a written date, before their order is known.
class _Date {
  const _Date(this.year, this.first, this.second, {required this.yearFirst});

  static _Date? parse(String text) {
    final trimmed = text.trim();
    final iso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(trimmed);
    if (iso != null) {
      return _Date(
        int.parse(iso[1]!),
        int.parse(iso[2]!),
        int.parse(iso[3]!),
        yearFirst: true,
      );
    }
    final other = RegExp(r'^(\d{1,2})([/.-])(\d{1,2})\2(\d{4})$')
        .firstMatch(trimmed);
    if (other == null) return null;
    return _Date(
      int.parse(other[4]!),
      int.parse(other[1]!),
      int.parse(other[3]!),
      yearFirst: false,
    );
  }

  final int year;
  final int first;
  final int second;
  final bool yearFirst;

  /// The day this is in the given order, or null if there is none.
  DateTime? read({required bool dayFirst}) {
    final (month, day) = yearFirst || !dayFirst
        ? (first, second)
        : (second, first);
    if (year < 1900 || year > 2199) return null;
    final date = DateTime(year, month, day);
    return date.month == month && date.day == day ? date : null;
  }
}

/// The fields of each record, with quoted delimiters and line breaks kept.
List<List<String>> _records(String text, String delimiter) {
  final records = <List<String>>[];
  var record = <String>[];
  final field = StringBuffer();
  var quoted = false;
  var wasQuoted = false;
  void endField() {
    record.add(field.toString());
    field.clear();
    wasQuoted = false;
  }

  void endRecord() {
    endField();
    records.add(record);
    record = [];
  }

  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    if (quoted) {
      if (char != '"') {
        field.write(char);
      } else if (i + 1 < text.length && text[i + 1] == '"') {
        field.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (char == delimiter) {
      endField();
    } else if (char == '\n' || char == '\r') {
      if (char == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
      endRecord();
    } else if (char == '"' && field.isEmpty && !wasQuoted) {
      quoted = wasQuoted = true;
    } else if (wasQuoted) {
      throw FormatException('Row ${records.length + 1}: A quote is misplaced.');
    } else {
      field.write(char);
    }
  }
  if (quoted) {
    throw FormatException('Row ${records.length + 1}: A quote is not closed.');
  }
  if (record.isNotEmpty || field.isNotEmpty || wasQuoted) endRecord();
  return records;
}
