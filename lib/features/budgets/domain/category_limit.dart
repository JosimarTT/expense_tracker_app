import '../../profiles/domain/category.dart';
import '../../transactions/domain/financial_transaction.dart';

/// One category's spending against its monthly limit.
class CategoryLimitProgress {
  const CategoryLimitProgress({
    required this.category,
    required this.limitMinor,
    required this.spentMinor,
  });

  final TransactionCategory category;
  final int limitMinor;
  final BigInt spentMinor;

  /// What remains of the limit; negative when over it.
  BigInt get leftMinor => BigInt.from(limitMinor) - spentMinor;
  bool get isOverLimit => leftMinor.isNegative;
  double get progress => (spentMinor / BigInt.from(limitMinor)).clamp(0, 1);
}

/// The limits to show for [month], sorted by category name. Expenses paid from
/// savings do not count, and an archived category needs spending to be listed.
List<CategoryLimitProgress> categoryLimitProgress({
  required String profileId,
  required DateTime month,
  required Iterable<TransactionCategory> categories,
  required Iterable<FinancialTransaction> transactions,
}) {
  final start = DateTime(month.year, month.month);
  final end = DateTime(month.year, month.month + 1);
  final spent = <String, BigInt>{};
  for (final transaction in transactions) {
    if (transaction.profileId != profileId ||
        transaction.type != TransactionType.expense ||
        transaction.paidFromSavings ||
        transaction.occurredAt.isBefore(start) ||
        !transaction.occurredAt.isBefore(end)) {
      continue;
    }
    final amount = BigInt.from(transaction.amountMinor);
    spent.update(
      transaction.categoryId,
      (value) => value + amount,
      ifAbsent: () => amount,
    );
  }
  return [
    for (final category in categories)
      if (category.monthlyLimitMinor case final limit?
          when !category.isArchived || spent.containsKey(category.id))
        CategoryLimitProgress(
          category: category,
          limitMinor: limit,
          spentMinor: spent[category.id] ?? BigInt.zero,
        ),
  ]..sort((a, b) {
    final byName = a.category.name.toLowerCase().compareTo(
      b.category.name.toLowerCase(),
    );
    return byName != 0 ? byName : a.category.id.compareTo(b.category.id);
  });
}
