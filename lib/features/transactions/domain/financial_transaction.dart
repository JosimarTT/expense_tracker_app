enum TransactionType {
  income,
  expense,
  savings;

  String get label => switch (this) {
    income => 'Income',
    expense => 'Expense',
    savings => 'Savings',
  };
}

class FinancialTransaction {
  FinancialTransaction({
    required this.id,
    required this.profileId,
    String? notes,
    required this.amountMinor,
    required this.type,
    required this.categoryId,
    required DateTime occurredAt,
    this.savingsMonth,
    this.paidFromSavings = false,
  }) : notes = notes?.trim() ?? '',
       occurredAt = occurredAt.toUtc() {
    if (id.trim().isEmpty ||
        profileId.trim().isEmpty ||
        categoryId.trim().isEmpty) {
      throw ArgumentError('Transaction identifiers must not be empty.');
    }
    if (amountMinor <= 0) {
      throw ArgumentError.value(
        amountMinor,
        'amountMinor',
        'Enter an amount greater than zero.',
      );
    }
    if (paidFromSavings && type != TransactionType.expense) {
      throw ArgumentError('Only an expense can be paid from savings.');
    }
  }

  final String id;
  final String profileId;
  final String notes;
  final int amountMinor;
  final TransactionType type;
  final String categoryId;
  final DateTime occurredAt;
  final String? savingsMonth;

  /// An expense paid with earlier savings rather than the month's income.
  final bool paidFromSavings;
}
