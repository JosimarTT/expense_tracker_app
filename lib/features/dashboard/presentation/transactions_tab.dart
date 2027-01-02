import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/l10n.dart';
import '../../profiles/domain/profile.dart';
import '../../transactions/domain/financial_transaction.dart';
import 'swipe_to_delete.dart';
import 'transaction_card.dart';
import 'type_filter_pills.dart';
import '../../profiles/domain/category.dart';

/// The Transactions tab below the header. A list of items rather than one
/// widget, so the page's [ListView] only lays out the rows in view.
List<Widget> transactionsTabItems(
  BuildContext context, {
  required LocalProfile profile,
  required List<TransactionCategory> categories,
  required List<FinancialTransaction> transactions,
  required TransactionType? selectedType,
  required ValueChanged<TransactionType?> onTypeSelected,
  required bool showSwipeHint,
  required VoidCallback onDismissSwipeHint,
  required Future<void> Function(FinancialTransaction) onDelete,
  required Widget? emptyState,
  required VoidCallback? onLoadMore,
}) {
  final theme = Theme.of(context);
  bool isDeletable(FinancialTransaction transaction) =>
      transaction.savingsMonth == null;

  Widget row(FinancialTransaction transaction) {
    final card = TransactionCard(
      profile: profile,
      categories: categories,
      transaction: transaction,
      dateText: DateFormat.jm().format(transaction.occurredAt.toLocal()),
    );
    final category = categories
        .where((category) => category.id == transaction.categoryId)
        .firstOrNull;
    final title = transaction.notes.isEmpty
        ? category?.name ?? transaction.categoryId
        : transaction.notes;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: isDeletable(transaction)
          ? Semantics(
              customSemanticsActions: {
                CustomSemanticsAction(
                  label: context.l10n.deleteNamed(title),
                ): () =>
                    onDelete(transaction),
              },
              child: SwipeToDelete(
                // Keeps a removed row's swipe from passing to the next one.
                key: ValueKey(transaction.id),
                dismissibleKey: ValueKey('swipe-${transaction.id}'),
                onDelete: () => onDelete(transaction),
                child: card,
              ),
            )
          : card,
    );
  }

  return [
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final type in [null, ...TransactionType.values])
          TransactionTypePill(
            type: type,
            selected: selectedType == type,
            onSelected: () => onTypeSelected(type),
          ),
      ],
    ),
    const SizedBox(height: 16),
    if (showSwipeHint && transactions.any(isDeletable)) ...[
      Card(
        key: const Key('swipe-hint'),
        margin: EdgeInsets.zero,
        color: theme.colorScheme.primaryContainer,
        child: ListTile(
          // The close button's own padding completes the 16px inset.
          contentPadding: const EdgeInsets.only(left: 16, right: 4),
          leading: Icon(
            Icons.swipe_left_rounded,
            color: theme.colorScheme.onPrimaryContainer,
          ),
          title: Text(
            context.l10n.swipeHint,
            style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
          ),
          trailing: IconButton(
            tooltip: context.l10n.dismissHint,
            icon: Icon(
              Icons.close,
              color: theme.colorScheme.onPrimaryContainer,
            ),
            onPressed: onDismissSwipeHint,
          ),
        ),
      ),
      const SizedBox(height: 16),
    ],
    ?emptyState,
    for (var index = 0; index < transactions.length; index++) ...[
      if (index == 0 ||
          !DateUtils.isSameDay(
            transactions[index - 1].occurredAt.toLocal(),
            transactions[index].occurredAt.toLocal(),
          ))
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Text(
            _dayLabel(context.l10n, transactions[index].occurredAt),
            style: theme.textTheme.labelLarge,
          ),
        ),
      row(transactions[index]),
    ],
    if (onLoadMore != null) ...[
      const SizedBox(height: 16),
      Center(
        child: OutlinedButton(
          onPressed: onLoadMore,
          child: Text(context.l10n.loadMore),
        ),
      ),
    ],
  ];
}

String _dayLabel(AppLocalizations l10n, DateTime date) {
  final local = date.toLocal();
  final today = DateUtils.dateOnly(DateTime.now());
  if (DateUtils.isSameDay(local, today)) return l10n.today;
  if (DateUtils.isSameDay(
    local,
    DateTime(today.year, today.month, today.day - 1),
  )) {
    return l10n.yesterday;
  }
  return DateFormat.yMMMd().format(local);
}
