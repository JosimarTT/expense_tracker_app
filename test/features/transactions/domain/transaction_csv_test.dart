import 'package:expense_tracker_app/core/errors/error_message.dart';
import 'package:expense_tracker_app/core/errors/user_error.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/core/money/minor_units.dart';
import 'package:expense_tracker_app/features/profiles/domain/category.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/domain/transaction_csv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _header =
    '\uFEFFDate,Time,Type,Category,Amount,Currency,Paid from savings,Notes,ID\r\n';

FinancialTransaction _entry({
  int amount = 123450,
  String? notes,
  String categoryId = 'food',
  bool paidFromSavings = false,
}) => FinancialTransaction(
  id: 't1',
  profileId: 'a',
  notes: notes,
  amountMinor: amount,
  type: TransactionType.expense,
  categoryId: categoryId,
  occurredAt: DateTime(2026, 3, 5, 9, 7),
  paidFromSavings: paidFromSavings,
);

String _csv(
  FinancialTransaction transaction, {
  int scale = 2,
  String separator = '.',
  String categoryName = 'Food',
  String language = 'en',
}) => transactionsCsv(
  [transaction],
  categories: [
    TransactionCategory(
      id: 'food',
      name: categoryName,
      type: TransactionType.expense,
      iconKey: 'category',
      colorArgb: 0xFF93B7E0,
      defaultBudgetBucket: 'needs',
      isArchived: true,
    ),
  ],
  currencyCode: 'PEN',
  currencyScale: scale,
  decimalSeparator: separator,
  language: language,
);

/// The single data row of [csv].
String _row(String csv) =>
    csv.substring(csv.indexOf('\r\n') + 2, csv.length - 2);

void main() {
  test('writes Spanish words and reads them back', () {
    final csv = _csv(
      _entry(paidFromSavings: true),
      categoryName: 'Comida',
      language: 'es',
    );
    expect(
      csv,
      '\uFEFFFecha,Hora,Tipo,Categoría,Monto,Moneda,Pagado con ahorros,Notas,ID'
      '\r\n2026-03-05,09:07,Gasto,Comida,1234.50,PEN,Sí,,t1\r\n',
    );
    for (final text in [csv, csv.replaceFirst(',Sí,', ',si,')]) {
      final row = parseTransactionsCsv(
        text,
        currencyCode: 'PEN',
        currencyScale: 2,
        dayFirst: true,
      ).rows.single;
      expect(row.type, TransactionType.expense);
      expect(row.categoryName, 'Comida');
      expect(row.paidFromSavings, isTrue);
      expect(row.amountMinor, 123450);
    }
  });

  test('skips automatic savings named in either language', () {
    const header =
        'Date,Time,Type,Category,Amount,Currency,Paid from savings,Notes,ID\n';
    final file = parseTransactionsCsv(
      '$header'
      '2026-03-31,00:00,Savings,Unused money,1,PEN,No,,a\n'
      '2026-03-31,00:00,Ahorro,Dinero sin usar,1,PEN,No,,b\n',
      currencyCode: 'PEN',
      currencyScale: 2,
      dayFirst: true,
    );
    expect(file.rows, isEmpty);
    expect(file.unusedMoneyRows, 2);
  });

  test('writes a header and one row per transaction', () {
    expect(
      _csv(_entry(notes: 'Café')),
      '${_header}2026-03-05,09:07,Expense,Food,1234.50,PEN,No,Café,t1\r\n',
    );
  });

  test('writes only the header without transactions', () {
    expect(
      transactionsCsv(
        const [],
        categories: const [],
        currencyCode: 'PEN',
        currencyScale: 2,
        decimalSeparator: '.',
        language: 'en',
      ),
      _header,
    );
  });

  test('quotes separators, quotes and line breaks', () {
    expect(
      _row(_csv(_entry(notes: 'a, "b"\nc'), categoryName: 'Food, drink')),
      '2026-03-05,09:07,Expense,"Food, drink",1234.50,PEN,No,"a, ""b""\nc",t1',
    );
    expect(_row(_csv(_entry(notes: 'a;b'))), contains(',a;b,'));
  });

  test('writes text that looks like a formula behind a tab', () {
    for (final start in ['=', '+', '-', '@', '＝', '＋', '－', '＠']) {
      final text = '${start}1';
      expect(
        _row(_csv(_entry(notes: text), categoryName: text)),
        '2026-03-05,09:07,Expense,"\t$text",1234.50,PEN,No,"\t$text",t1',
        reason: start,
      );
    }
    expect(
      _row(_csv(_entry(notes: 'a=b-c'), categoryName: 'Food+')),
      '2026-03-05,09:07,Expense,Food+,1234.50,PEN,No,a=b-c,t1',
    );
  });

  test('uses semicolons beside a decimal comma', () {
    final csv = _csv(_entry(notes: 'a;b, c'), separator: ',');
    expect(csv, startsWith('\uFEFFDate;Time;Type;'));
    expect(
      _row(csv),
      '2026-03-05;09:07;Expense;Food;1234,50;PEN;No;"a;b, c";t1',
    );
  });

  test('writes exact amounts at every scale', () {
    for (final (amount, scale, text) in [
      (1500, 0, '1500'),
      (5, 2, '0.05'),
      (1234, 3, '1.234'),
      (maxMinorUnits, 2, '92233720368547758.07'),
    ]) {
      expect(
        _row(_csv(_entry(amount: amount), scale: scale)),
        contains(',$text,PEN,'),
      );
    }
  });

  test('marks spending from savings and keeps an unknown category ID', () {
    expect(
      _row(_csv(_entry(paidFromSavings: true, categoryId: 'gone'))),
      '2026-03-05,09:07,Expense,gone,1234.50,PEN,Yes,,t1',
    );
  });

  TransactionCsv parse(String text, {int scale = 2, bool dayFirst = true}) =>
      parseTransactionsCsv(
        text,
        currencyCode: 'PEN',
        currencyScale: scale,
        dayFirst: dayFirst,
      );

  /// A file of [rows] as the app writes them.
  String file(List<String> rows) => '$_header${rows.join('\r\n')}\r\n';

  String line({
    String date = '2026-03-05',
    String time = '09:07',
    String type = 'Expense',
    String category = 'Food',
    String amount = '12.50',
    String currency = 'PEN',
    String paid = 'No',
    String notes = '',
    String id = '',
  }) => '$date,$time,$type,$category,$amount,$currency,$paid,$notes,$id';

  String problem(String text, {int scale = 2}) {
    try {
      parse(text, scale: scale);
    } on UserError catch (error) {
      return errorMessage(lookupAppLocalizations(const Locale('en')), error);
    }
    return fail('The file was read.');
  }

  test('reads an export back at any scale and separator', () {
    for (final (amount, scale) in [(1500, 0), (5, 2), (1234567, 3)]) {
      for (final separator in ['.', ',']) {
        final entry = _entry(
          amount: amount,
          notes: 'a, "b"; c\nd',
          paidFromSavings: true,
        );
        final read = parse(
          _csv(entry, scale: scale, separator: separator),
          scale: scale,
        ).rows.single;
        expect(read.id, 't1');
        expect(read.occurredAt, DateTime(2026, 3, 5, 9, 7));
        expect(read.type, TransactionType.expense);
        expect(read.categoryName, 'Food');
        expect(read.amountMinor, amount);
        expect(read.paidFromSavings, isTrue);
        expect(read.notes, entry.notes);
      }
    }
  });

  test('reads text that looks like a formula back unchanged', () {
    for (final separator in ['.', ',']) {
      final read = parse(
        _csv(
          _entry(notes: '- milk'),
          categoryName: '=Food',
          separator: separator,
        ),
      ).rows.single;
      expect(read.notes, '- milk');
      expect(read.categoryName, '=Food');
    }
  });

  test('reads a file that a spreadsheet saved again', () {
    final read = parse(
      'ID;notes;Extra;DATE;Time;Type;Category;Amount;Currency;'
      'Paid from savings\n'
      ';;x;25.3.2026;9:07:30 p. m.; expense ;Food;12,5;pen;YES\n'
      ';;;;;;;;;\n'
      't2;;;1/4/2026;12:00 AM;Income;Salary;3;PEN;no\n',
    );
    expect(read.ambiguousDate, isNull);
    final [first, second] = read.rows;
    expect(first.id, isNull);
    expect(first.occurredAt, DateTime(2026, 3, 25, 21, 7, 30));
    expect(first.amountMinor, 1250);
    expect(first.paidFromSavings, isTrue);
    expect(second.id, 't2');
    expect(second.occurredAt, DateTime(2026, 4, 1));
    expect(second.type, TransactionType.income);
  });

  test('lets one date settle the order of day and month', () {
    final read = parse(file([line(date: '3/5/2026'), line(date: '3/25/2026')]));
    expect(read.rows.first.occurredAt, DateTime(2026, 3, 5, 9, 7));
    expect(read.ambiguousDate, isNull);
  });

  test('uses the given order only when the dates leave it open', () {
    final text = file([line(date: '4/4/2026'), line(date: '3/5/2026')]);
    final byDay = parse(text);
    final byMonth = parse(text, dayFirst: false);
    expect(byDay.rows.last.occurredAt, DateTime(2026, 5, 3, 9, 7));
    expect(byMonth.rows.last.occurredAt, DateTime(2026, 3, 5, 9, 7));
    expect(byDay.ambiguousDate!.text, '3/5/2026');
    expect(byDay.ambiguousDate!.dayFirst, DateTime(2026, 5, 3));
    expect(byDay.ambiguousDate!.monthFirst, DateTime(2026, 3, 5));
    expect(parse(file([line(date: '4/4/2026')])).ambiguousDate, isNull);
  });

  test('skips automatic savings, whatever their other values', () {
    final read = parse(
      file([line(type: 'Savings', category: 'Unused money', amount: 'x')]),
    );
    expect(read.rows, isEmpty);
    expect(read.unusedMoneyRows, 1);
  });

  test('refuses a row it cannot read exactly', () {
    for (final (row, message) in [
      (line(date: '5/3/26'), 'date'),
      (line(date: '2026-02-30'), 'date'),
      (line(date: '1899-12-31'), 'date'),
      (line(time: '24:00'), 'time'),
      (line(time: '13:00 PM'), 'time'),
      (line(type: 'Gift'), 'type'),
      (line(category: ' '), 'category'),
      (line(amount: '"1,234.50"'), 'amount'),
      (line(amount: '1.23E+05'), 'amount'),
      (line(amount: '0'), 'amount'),
      (line(amount: '-3'), 'amount'),
      (line(amount: '1.234'), 'amount'),
      (line(currency: 'USD'), 'currency'),
      (line(paid: 'Maybe'), 'Yes or No'),
      (line(type: 'Income', paid: 'Yes'), 'Only an expense'),
    ]) {
      final text = problem(file([line(), row]));
      expect(text, startsWith('Row 3: '), reason: row);
      expect(text, contains(message), reason: row);
    }
  });

  test('refuses a comma that could be grouping with three places', () {
    expect(
      problem(file([line(amount: '"1,234"')]), scale: 3),
      contains('amount'),
    );
    expect(
      parse(file([line(amount: '1.234')]), scale: 3).rows.single.amountMinor,
      1234,
    );
  });

  test('refuses dates that need different orders', () {
    expect(
      problem(file([line(date: '25/3/2026'), line(date: '3/25/2026')])),
      startsWith('Row 3: The date'),
    );
  });

  test('counts further problems and refuses a repeated ID', () {
    expect(
      problem(file([line(id: 'a'), line(id: 'a'), line(amount: 'x')])),
      'Row 3: This ID is used by an earlier row. 1 more row has problems.',
    );
  });

  test('refuses missing columns and broken quotes', () {
    expect(problem(''), contains('missing these columns: Date, Time'));
    expect(problem('Date,Time\r\n'), contains('Type, Category'));
    expect(
      problem(file([line(notes: '"open')])),
      'Row 2: A quote is not closed.',
    );
    expect(
      problem(file([line(notes: '"a"b')])),
      'Row 2: A quote is misplaced.',
    );
  });
}
