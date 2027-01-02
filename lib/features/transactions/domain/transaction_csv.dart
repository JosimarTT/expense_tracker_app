import '../../../core/errors/user_error.dart';
import '../../../core/money/decimal_input.dart';
import '../../profiles/domain/category.dart';
import 'csv_words.dart';
import 'financial_transaction.dart';

/// [transactions] as the text of a CSV file, for spreadsheets and a later
/// import. A comma [decimalSeparator] separates the columns with semicolons, as
/// spreadsheets in those regions expect.
String transactionsCsv(
  Iterable<FinancialTransaction> transactions, {
  required Iterable<TransactionCategory> categories,
  required String currencyCode,
  required int currencyScale,
  required String decimalSeparator,
  required String language,
}) {
  final words = csvWords(language);
  final delimiter = decimalSeparator == ',' ? ';' : ',';
  final names = {for (final category in categories) category.id: category.name};
  final needsQuotes = RegExp('["\t\r\n$delimiter]');
  String line(List<String> fields) =>
      '${fields.map((field) => field.contains(needsQuotes) ? '"${field.replaceAll('"', '""')}"' : field).join(delimiter)}\r\n';
  String pad(int value, [int width = 2]) =>
      value.toString().padLeft(width, '0');

  // The byte order mark makes Excel read the file as UTF-8.
  final csv = StringBuffer('\uFEFF')..write(line(words.columns));
  for (final transaction in transactions) {
    final date = transaction.occurredAt.toLocal();
    csv.write(
      line([
        '${pad(date.year, 4)}-${pad(date.month)}-${pad(date.day)}',
        '${pad(date.hour)}:${pad(date.minute)}',
        words.types[transaction.type.index],
        _asText(names[transaction.categoryId] ?? transaction.categoryId),
        formatScaledDecimal(
          transaction.amountMinor,
          currencyScale,
          decimalSeparator: decimalSeparator,
        ),
        currencyCode,
        (transaction.paidFromSavings ? words.yes : words.no).first,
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

/// Reads an export in any language of the app, also after a spreadsheet saved it again. [dayFirst] applies
/// only when no date of the file settles the order of day and month.
///
/// Throws a [UserError] if any row cannot be read exactly: an import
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
  final columns = [
    for (var column = 0; column < _Column.values.length; column++)
      csvLanguages.values
          .map((words) => names.indexOf(words.columns[column].toLowerCase()))
          .firstWhere((index) => index >= 0, orElse: () => -1),
  ];
  final missing = [
    for (final (column, index) in columns.indexed)
      if (index < 0) column,
  ];
  if (missing.isNotEmpty) throw CsvColumnsError(missing);

  // Spreadsheet row numbers, from 1 for the header.
  final data = <(int, String Function(_Column))>[];
  for (var index = 1; index < records.length; index++) {
    final record = records[index];
    if (record.every((field) => field.trim().isEmpty)) continue;
    data.add((
      index + 1,
      (column) => columns[column.index] < record.length
          ? record[columns[column.index]]
          : '',
    ));
  }

  bool isUnusedMoney(String Function(_Column) field) {
    final category = field(_Column.category).trim().toLowerCase();
    return _type(field(_Column.type)) == TransactionType.savings &&
        csvLanguages.values.any(
          (words) => words.unusedMoney.toLowerCase() == category,
        );
  }

  // The order every unambiguous date requires.
  bool? required;
  AmbiguousDate? ambiguous;
  for (final (_, field) in data) {
    if (isUnusedMoney(field)) continue;
    final date = _Date.parse(field(_Column.date));
    if (date == null) continue;
    final byDay = date.read(dayFirst: true);
    final byMonth = date.read(dayFirst: false);
    if (byDay != null && byMonth == null) required ??= true;
    if (byMonth != null && byDay == null) required ??= false;
    if (byDay != null && byMonth != null && byDay != byMonth) {
      ambiguous ??= AmbiguousDate(
        text: field(_Column.date).trim(),
        dayFirst: byDay,
        monthFirst: byMonth,
      );
    }
  }
  final order = required ?? dayFirst;

  final rows = <CsvTransaction>[];
  final ids = <String>{};
  var unusedMoneyRows = 0;
  (int, UserError)? firstProblem;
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
        throw const ProblemError(Problem.csvRepeatedId);
      }
      rows.add(row);
    } on UserError catch (error) {
      firstProblem ??= (number, error);
      problems++;
    }
  }
  if (firstProblem case (final row, final cause)) {
    throw CsvRowError(row, cause, more: problems - 1);
  }
  return TransactionCsv(
    rows: rows,
    unusedMoneyRows: unusedMoneyRows,
    ambiguousDate: required == null ? ambiguous : null,
  );
}

/// The columns, in the order of [CsvWords.columns].
enum _Column {
  date,
  time,
  type,
  category,
  amount,
  currency,
  paidFromSavings,
  notes,
  id,
}

/// The type a word of any language names, or null.
TransactionType? _type(String text) {
  final word = text.trim().toLowerCase();
  for (final words in csvLanguages.values) {
    final index = words.types.indexWhere((type) => type.toLowerCase() == word);
    if (index >= 0) return TransactionType.values[index];
  }
  return null;
}

CsvTransaction _transaction(
  String Function(_Column) field, {
  required String currencyCode,
  required int currencyScale,
  required String delimiter,
  required bool dayFirst,
}) {
  final date = _Date.parse(field(_Column.date))?.read(dayFirst: dayFirst);
  if (date == null) {
    throw CsvValueError(CsvField.date, field(_Column.date).trim());
  }
  final (hour, minute, second) = _time(field(_Column.time));
  final type = _type(field(_Column.type));
  if (type == null) throw const ProblemError(Problem.csvType);
  final categoryName = field(_Column.category).trim();
  if (categoryName.isEmpty) {
    throw const ProblemError(Problem.csvEmptyCategory);
  }
  if (field(_Column.currency).trim().toUpperCase() != currencyCode) {
    throw CsvValueError(CsvField.currency, currencyCode);
  }
  final paidText = field(_Column.paidFromSavings).trim().toLowerCase();
  bool says(List<String> Function(CsvWords) choices) => csvLanguages.values.any(
    (words) => choices(words).any((word) => word.toLowerCase() == paidText),
  );
  final paid = says((words) => words.yes);
  if (!paid && !says((words) => words.no)) {
    throw const ProblemError(Problem.csvPaidValue);
  }
  if (paid && type != TransactionType.expense) {
    throw const ProblemError(Problem.csvPaidNotExpense);
  }
  final id = field(_Column.id).trim();
  return CsvTransaction(
    id: id.isEmpty ? null : id,
    occurredAt: DateTime(date.year, date.month, date.day, hour, minute, second),
    type: type,
    categoryName: categoryName,
    amountMinor: _amount(field(_Column.amount), currencyScale, delimiter),
    paidFromSavings: paid,
    notes: field(_Column.notes).trim(),
  );
}

int _amount(String text, int scale, String delimiter) {
  // With three places, the other separator could as well mean thousands.
  final grouping = delimiter == ';' ? '.' : ',';
  var amount = 0;
  if (scale < 3 || !text.contains(grouping)) {
    try {
      amount = parseScaledDecimal(text, scale);
    } on UserError {
      // Reported below, with the text of the file.
    }
  }
  if (amount <= 0) {
    throw CsvValueError(CsvField.amount, text.trim(), scale: scale);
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
  throw CsvValueError(CsvField.time, text.trim());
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
      throw CsvQuoteError(records.length + 1, unclosed: false);
    } else {
      field.write(char);
    }
  }
  if (quoted) {
    throw CsvQuoteError(records.length + 1, unclosed: true);
  }
  if (record.isNotEmpty || field.isNotEmpty || wasQuoted) endRecord();
  return records;
}
