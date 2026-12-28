import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../domain/entities/financial_transaction.dart';

extension TransactionTypePresentation on TransactionType {
  IconData get icon => switch (this) {
    TransactionType.income => Icons.call_received_rounded,
    TransactionType.expense => Icons.call_made_rounded,
    TransactionType.savings => Icons.savings_rounded,
  };
}

/// The type's icon in its semantic color.
class TransactionTypeIcon extends StatelessWidget {
  const TransactionTypeIcon({required this.type, super.key});

  final TransactionType type;

  @override
  Widget build(BuildContext context) {
    final semantic = Theme.of(context).extension<AppSemanticColors>()!;
    return Icon(
      type.icon,
      size: 24,
      color: switch (type) {
        TransactionType.income => semantic.onIncomeContainer,
        TransactionType.expense => semantic.onExpenseContainer,
        TransactionType.savings => semantic.onInfoContainer,
      },
    );
  }
}
