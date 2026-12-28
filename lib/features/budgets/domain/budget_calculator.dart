import '../../../core/money/minor_units.dart';
import '../../transactions/domain/financial_transaction.dart';
import 'budget_rule.dart';

class BucketProgress {
  const BucketProgress({
    required this.bucket,
    required this.targetMinor,
    required this.spentMinor,
  });

  final BudgetBucket bucket;
  final int targetMinor;
  final int spentMinor;
  bool get isOverBudget => spentMinor > targetMinor;
  double get progress => targetMinor == 0
      ? (spentMinor == 0 ? 0 : 1)
      : (spentMinor / targetMinor).clamp(0, 1);
}

class BudgetSummary {
  BudgetSummary({
    required this.incomeMinor,
    required this.expenseMinor,
    this.savingsMinor = 0,
    this.expenseFromSavingsMinor = 0,
    required Iterable<BucketProgress> buckets,
  }) : buckets = List.unmodifiable(buckets);

  final int incomeMinor;
  final int expenseMinor;
  final int savingsMinor;

  /// The part of [expenseMinor] paid from savings, which is in no bucket.
  final int expenseFromSavingsMinor;
  final List<BucketProgress> buckets;
  int get expenseFromIncomeMinor => expenseMinor - expenseFromSavingsMinor;
}

class BudgetCalculator {
  const BudgetCalculator();

  int _add(int left, int right) {
    final result = BigInt.from(left) + BigInt.from(right);
    if (result > maxMinorUnitsBig) {
      throw StateError(
        'Monthly totals exceed the supported 64-bit minor-unit range.',
      );
    }
    return result.toInt();
  }

  /// [categoryBuckets] maps expense category IDs to bucket IDs.
  BudgetSummary calculate({
    required BudgetRule rule,
    required Map<String, String> categoryBuckets,
    required Iterable<FinancialTransaction> transactions,
  }) {
    var income = 0;
    var expenses = 0;
    var savings = 0;
    var fromSavings = 0;
    final spent = {for (final bucket in rule.buckets) bucket.id: 0};
    for (final transaction in transactions) {
      if (transaction.profileId != rule.profileId ||
          transaction.occurredAt.isBefore(rule.periodStart) ||
          !transaction.occurredAt.isBefore(rule.periodEnd)) {
        continue;
      }
      if (transaction.type == TransactionType.income) {
        income = _add(income, transaction.amountMinor);
      } else if (transaction.type == TransactionType.savings) {
        savings = _add(savings, transaction.amountMinor);
      } else {
        expenses = _add(expenses, transaction.amountMinor);
        if (transaction.paidFromSavings) {
          fromSavings += transaction.amountMinor;
        } else {
          final bucketId = categoryBuckets[transaction.categoryId];
          if (spent[bucketId] case final current?) {
            spent[bucketId!] = current + transaction.amountMinor;
          }
        }
      }
      final remaining =
          BigInt.from(income) -
          BigInt.from(expenses - fromSavings) -
          BigInt.from(savings);
      if (remaining < -maxMinorUnitsBig - BigInt.one) {
        throw StateError(
          'Remaining amount exceeds the supported 64-bit minor-unit range.',
        );
      }
    }
    // BigInt prevents intermediate overflow; largest remainders preserve cents.
    final denominator = BigInt.from(10000);
    final products = [
      for (final bucket in rule.buckets)
        BigInt.from(income) * BigInt.from(bucket.allocationBps),
    ];
    final targets = [
      for (final product in products) (product ~/ denominator).toInt(),
    ];
    var remainder = income - targets.fold(0, (sum, value) => sum + value);
    final order = List.generate(targets.length, (index) => index)
      ..sort((a, b) {
        final compared = (products[b] % denominator).compareTo(
          products[a] % denominator,
        );
        return compared != 0
            ? compared
            : rule.buckets[a].id.compareTo(rule.buckets[b].id);
      });
    for (final index in order) {
      if (remainder == 0) break;
      targets[index]++;
      remainder--;
    }
    return BudgetSummary(
      incomeMinor: income,
      expenseMinor: expenses,
      savingsMinor: savings,
      expenseFromSavingsMinor: fromSavings,
      buckets: [
        for (var index = 0; index < rule.buckets.length; index++)
          BucketProgress(
            bucket: rule.buckets[index],
            targetMinor: targets[index],
            spentMinor: rule.buckets[index].id == 'savings'
                ? savings
                : spent[rule.buckets[index].id]!,
          ),
      ],
    );
  }
}
