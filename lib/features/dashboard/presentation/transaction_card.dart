import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../../core/widgets/amount_placement.dart';
import '../../profiles/domain/category_options.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/category_avatar.dart';
import '../../profiles/presentation/profile_money.dart';
import '../../transactions/domain/financial_transaction.dart';
import '../../transactions/presentation/transaction_dialog.dart';
import '../../transactions/presentation/transaction_type_icon.dart';
import '../../profiles/domain/category.dart';

/// One transaction of the Home or Transactions list. Tapping it opens the
/// editor, except for generated savings.
class TransactionCard extends StatelessWidget {
  const TransactionCard({
    required this.profile,
    required this.categories,
    required this.transaction,
    required this.dateText,
    super.key,
  });

  final LocalProfile profile;
  final List<TransactionCategory> categories;
  final FinancialTransaction transaction;

  /// The short date or time shown with the amount.
  final String dateText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = theme.extension<AppSemanticColors>()!;
    final category = categories
        .where((category) => category.id == transaction.categoryId)
        .firstOrNull;
    final colorArgb = category?.colorArgb ?? CategoryOptions.neutralColor;
    final amountText =
        '${transaction.type.amountSign}'
        '${formatProfileMoney(context, profile, transaction.amountMinor)}';
    final amountLabel = Text(
      amountText,
      key: ValueKey('transaction-amount-${transaction.id}'),
      style: theme.textTheme.titleMedium?.copyWith(
        color: transaction.type.foregroundColor(semantic),
      ),
    );
    final dateLabel = Tooltip(
      message: DateFormat.yMMMd().add_jm().format(
        transaction.occurredAt.toLocal(),
      ),
      child: Text(
        dateText,
        key: ValueKey('transaction-date-${transaction.id}'),
        textAlign: TextAlign.right,
        style: theme.textTheme.labelSmall,
      ),
    );
    final sideAmount = fitsAmountBeside(context, amountText);
    final details = [
      if (transaction.notes.isNotEmpty) Text(transaction.notes),
      if (!sideAmount) ...[amountLabel, dateLabel],
      if (transaction.paidFromSavings) const Text('Paid from savings'),
      if (transaction.savingsMonth != null)
        const Text('Automatic; edit source transactions to recalculate'),
    ];
    return Card(
      margin: EdgeInsets.zero,
      color: CategoryAvatar.rowTint(theme.colorScheme, colorArgb),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        // A row with only the category stays as tall as the others.
        minTileHeight: 72,
        subtitleTextStyle: theme.textTheme.bodyMedium?.copyWith(
          color: theme.textTheme.bodyLarge?.color,
        ),
        leading: CategoryAvatar(
          colorArgb: colorArgb,
          iconKey: category?.iconKey ?? 'category',
          onTintedRow: true,
        ),
        title: Text(category?.name ?? transaction.categoryId),
        // Null, not empty, so that the category alone is centered.
        subtitle: details.isEmpty
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: details,
              ),
        onTap: transaction.savingsMonth != null
            ? null
            : () => showAdaptiveForm<void>(
                context: context,
                builder: (_) => TransactionDialog(
                  profile: profile,
                  categories: categories,
                  existing: transaction,
                ),
              ),
        trailing: sideAmount
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [amountLabel, dateLabel],
              )
            : null,
      ),
    );
  }
}
