import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../domain/financial_transaction.dart';

extension TransactionTypePresentation on TransactionType {
  IconData get icon => switch (this) {
    TransactionType.income => Icons.call_received_rounded,
    TransactionType.expense => Icons.call_made_rounded,
    TransactionType.savings => Icons.savings_rounded,
  };

  /// Savings are set aside rather than earned or spent, so they have none.
  String get amountSign => switch (this) {
    TransactionType.income => '+',
    TransactionType.expense => '-',
    TransactionType.savings => '',
  };

  Color amountColor(AppSemanticColors semantic) => switch (this) {
    TransactionType.income => semantic.income,
    TransactionType.expense => semantic.expense,
    TransactionType.savings => semantic.info,
  };

  /// The type's color for text and icons on cards and its own container.
  Color foregroundColor(AppSemanticColors semantic) => switch (this) {
    TransactionType.income => semantic.onIncomeContainer,
    TransactionType.expense => semantic.onExpenseContainer,
    TransactionType.savings => semantic.onInfoContainer,
  };
}

/// The type's icon in its semantic color.
class TransactionTypeIcon extends StatelessWidget {
  const TransactionTypeIcon({required this.type, super.key});

  final TransactionType type;

  @override
  Widget build(BuildContext context) {
    final semantic = Theme.of(context).extension<AppSemanticColors>()!;
    return Icon(type.icon, size: 24, color: type.foregroundColor(semantic));
  }
}
