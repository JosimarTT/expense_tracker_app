import 'package:expense_tracker_app/features/transactions/domain/entities/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:expense_tracker_app/features/transactions/domain/transaction_filter.dart';

extension AllTransactions on TransactionRepository {
  /// Every active transaction of [profileId], newest first.
  Stream<List<FinancialTransaction>> watchAll(String profileId) =>
      watchPage(profileId, TransactionFilter()).map((page) => page.items);
}
