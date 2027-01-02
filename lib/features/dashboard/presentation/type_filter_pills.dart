import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/l10n/l10n.dart';
import '../../transactions/domain/financial_transaction.dart';
import '../../transactions/presentation/transaction_type_label.dart';

/// Type pill shared by the Transactions header, the filter sheet and the Stats
/// trend. A selected type uses its semantic container and foreground colors;
/// "All" (null) keeps the default selected style.
class TransactionTypePill extends StatelessWidget {
  const TransactionTypePill({
    super.key,
    required this.type,
    required this.selected,
    required this.onSelected,
  });

  final TransactionType? type;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final semantic = Theme.of(context).extension<AppSemanticColors>()!;
    final (container, foreground) = switch (type) {
      TransactionType.income => (
        semantic.incomeContainer,
        semantic.onIncomeContainer,
      ),
      TransactionType.expense => (
        semantic.expenseContainer,
        semantic.onExpenseContainer,
      ),
      TransactionType.savings => (
        semantic.infoContainer,
        semantic.onInfoContainer,
      ),
      null => (null, null),
    };
    final label = Text(type?.label(context.l10n) ?? context.l10n.all);
    return ChoiceChip(
      shape: container == null || !selected
          ? const StadiumBorder()
          : StadiumBorder(side: BorderSide(color: foreground!)),
      showCheckmark: false,
      label: foreground == null || !selected
          ? label
          : DefaultTextStyle.merge(
              style: TextStyle(color: foreground),
              child: label,
            ),
      selectedColor: container,
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}
