import '../../../core/l10n/l10n.dart';
import '../domain/financial_transaction.dart';

extension TransactionTypeLabel on TransactionType {
  String label(AppLocalizations l10n) => switch (this) {
    TransactionType.income => l10n.typeIncome,
    TransactionType.expense => l10n.typeExpense,
    TransactionType.savings => l10n.typeSavings,
  };
}
