import '../../transactions/domain/financial_transaction.dart';

class TransactionCategory {
  static const unusedMoneyId = 'unused_money';
  const TransactionCategory({
    required this.id,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorArgb,
    required this.defaultBudgetBucket,
    this.isArchived = false,
    this.monthlyLimitMinor,
    this.goalMinor,
    this.goalDate,
  });

  final String id;
  final String name;
  final TransactionType type;
  final String iconKey;
  final int colorArgb;
  final String? defaultBudgetBucket;
  final bool isArchived;

  /// The most to spend in a calendar month; only for expense categories.
  final int? monthlyLimitMinor;

  /// The amount to save up to; only for savings categories.
  final int? goalMinor;

  /// The calendar date to reach [goalMinor] by; null without a goal or date.
  final DateTime? goalDate;
  bool get isSystem => id == unusedMoneyId;
}

abstract interface class CategoryRepository {
  Stream<List<TransactionCategory>> watchCategories(String profileId);
  Future<void> save(String profileId, TransactionCategory category);
  Future<void> setArchived({
    required String profileId,
    required String categoryId,
    required bool archived,
  });
  Future<void> delete({required String profileId, required String categoryId});
  Future<bool> canDelete({
    required String profileId,
    required String categoryId,
  });
}
