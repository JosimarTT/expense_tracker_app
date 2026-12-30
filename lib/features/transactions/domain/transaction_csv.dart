import '../../../core/money/decimal_input.dart';
import '../../profiles/domain/category.dart';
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
}) {
  final delimiter = decimalSeparator == ',' ? ';' : ',';
  final names = {for (final category in categories) category.id: category.name};
  final needsQuotes = RegExp('["\r\n$delimiter]');
  String line(List<String> fields) =>
      '${fields.map((field) => field.contains(needsQuotes) ? '"${field.replaceAll('"', '""')}"' : field).join(delimiter)}\r\n';
  String pad(int value, [int width = 2]) =>
      value.toString().padLeft(width, '0');

  // The byte order mark makes Excel read the file as UTF-8.
  final csv = StringBuffer('\uFEFF')
    ..write(
      line(const [
        'Date',
        'Time',
        'Type',
        'Category',
        'Amount',
        'Currency',
        'Paid from savings',
        'Notes',
        'ID',
      ]),
    );
  for (final transaction in transactions) {
    final date = transaction.occurredAt.toLocal();
    csv.write(
      line([
        '${pad(date.year, 4)}-${pad(date.month)}-${pad(date.day)}',
        '${pad(date.hour)}:${pad(date.minute)}',
        transaction.type.label,
        names[transaction.categoryId] ?? transaction.categoryId,
        formatScaledDecimal(
          transaction.amountMinor,
          currencyScale,
          decimalSeparator: decimalSeparator,
        ),
        currencyCode,
        transaction.paidFromSavings ? 'Yes' : 'No',
        transaction.notes,
        transaction.id,
      ]),
    );
  }
  return csv.toString();
}
