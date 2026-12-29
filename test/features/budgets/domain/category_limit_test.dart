import 'package:expense_tracker_app/core/money/minor_units.dart';
import 'package:expense_tracker_app/features/budgets/domain/category_limit.dart';
import 'package:expense_tracker_app/features/profiles/domain/category.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

TransactionCategory category(String id, {int? limit, bool archived = false}) =>
    TransactionCategory(
      id: id,
      name: id,
      type: TransactionType.expense,
      iconKey: 'category',
      colorArgb: 0xFF93B7E0,
      defaultBudgetBucket: 'wants',
      isArchived: archived,
      monthlyLimitMinor: limit,
    );

FinancialTransaction entry(
  String categoryId,
  int amount, {
  String profileId = 'a',
  TransactionType type = TransactionType.expense,
  DateTime? at,
  bool fromSavings = false,
}) => FinancialTransaction(
  id: '$categoryId-$amount',
  profileId: profileId,
  notes: '',
  amountMinor: amount,
  type: type,
  categoryId: categoryId,
  occurredAt: at ?? DateTime(2026, 3, 15),
  paidFromSavings: fromSavings,
);

List<CategoryLimitProgress> limits(
  List<TransactionCategory> categories,
  List<FinancialTransaction> transactions,
) => categoryLimitProgress(
  profileId: 'a',
  month: DateTime(2026, 3),
  categories: categories,
  transactions: transactions,
);

void main() {
  test('counts only the month\'s income-paid expenses of the profile', () {
    final result = limits(
      [category('dining', limit: 1000)],
      [
        entry('dining', 600, at: DateTime(2026, 3)),
        entry('dining', 400, at: DateTime(2026, 3, 31, 23, 59)),
        entry('dining', 1, at: DateTime(2026, 2, 28, 23, 59)),
        entry('dining', 2, at: DateTime(2026, 4)),
        entry('dining', 3, profileId: 'b'),
        entry('dining', 4, type: TransactionType.income),
        entry('dining', 5, fromSavings: true),
      ],
    ).single;
    expect(result.spentMinor, BigInt.from(1000));
    expect(result.leftMinor, BigInt.zero);
    expect(result.isOverLimit, isFalse);
    expect(result.progress, 1);
  });

  test('sorts by name and lists an archived category only with spending', () {
    final result = limits(
      [
        category('travel', limit: 100),
        category('unused', limit: 100, archived: true),
        category('old', limit: 100, archived: true),
        category('pets'),
        category('Dining', limit: 100),
      ],
      [entry('old', 150), entry('pets', 1)],
    );
    expect(
      [for (final row in result) row.category.id],
      ['Dining', 'old', 'travel'],
    );
    expect(result[1].isOverLimit, isTrue);
    expect(result[1].leftMinor, BigInt.from(-50));
    expect(result.last.progress, 0);
  });

  test('keeps totals beyond 64 bits exact', () {
    final result = limits(
      [category('dining', limit: 1)],
      [
        entry('dining', maxMinorUnitsBig.toInt()),
        entry('dining', maxMinorUnitsBig.toInt()),
      ],
    ).single;
    expect(result.spentMinor, maxMinorUnitsBig * BigInt.two);
    expect(result.progress, 1);
  });
}
