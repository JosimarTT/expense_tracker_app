import 'package:expense_tracker_app/core/money/minor_units.dart';
import 'package:expense_tracker_app/features/profiles/domain/category.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/domain/transaction_csv.dart';
import 'package:flutter_test/flutter_test.dart';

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
);

/// The single data row of [csv].
String _row(String csv) =>
    csv.substring(csv.indexOf('\r\n') + 2, csv.length - 2);

void main() {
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
}
