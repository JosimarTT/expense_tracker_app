import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/text_width.dart';
import '../../budgets/domain/budget_calculator.dart';
import '../../transactions/domain/financial_transaction.dart';
import '../../transactions/presentation/transaction_type_icon.dart';

class DashboardSummaryCard extends StatelessWidget {
  const DashboardSummaryCard({
    required this.summary,
    required this.formatAmount,
    this.savingsLeft,
    super.key,
  });

  final BudgetSummary summary;
  final String Function(int) formatAmount;

  /// The formatted all-time savings left; null hides the line.
  final String? savingsLeft;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = theme.extension<AppSemanticColors>()!;
    final expenses = _SummaryMetric(
      label: context.l10n.expenses,
      type: TransactionType.expense,
      amount: '-${formatAmount(summary.expenseMinor)}',
      amountStyle: theme.textTheme.headlineMedium,
      icon: TransactionType.expense.icon,
      background: semantic.expenseContainer,
      accent: semantic.onExpenseContainer,
      incomeShare: summary.incomeMinor > 0
          ? (summary.expenseFromIncomeMinor, summary.incomeMinor)
          : null,
      // Spending from savings splits the total, so that the percentage is read
      // against the part that income paid for.
      // Non-breaking spaces keep each amount with its label, so that the line
      // only wraps after the dot.
      note: summary.expenseFromSavingsMinor > 0
          ? context.l10n.fromIncomeAndSavings(
              formatAmount(summary.expenseFromIncomeMinor),
              formatAmount(summary.expenseFromSavingsMinor),
            )
          : null,
    );
    final income = _SummaryMetric(
      label: context.l10n.incomeLabel,
      type: TransactionType.income,
      amount: '+${formatAmount(summary.incomeMinor)}',
      amountStyle: theme.textTheme.titleLarge,
      icon: TransactionType.income.icon,
      background: semantic.incomeContainer,
      accent: semantic.onIncomeContainer,
    );
    final savings = _SummaryMetric(
      label: context.l10n.savingsLabel,
      type: TransactionType.savings,
      amount: formatAmount(summary.savingsMinor),
      amountStyle: theme.textTheme.titleLarge,
      icon: TransactionType.savings.icon,
      background: semantic.infoContainer,
      accent: semantic.onInfoContainer,
      note: savingsLeft == null ? null : context.l10n.savedLeft('$savingsLeft'),
    );
    return Column(
      key: const Key('dashboard-summary'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        expenses,
        LayoutBuilder(
          builder: (context, constraints) {
            final half = (constraints.maxWidth - 12) / 2;
            if (income.minWidth(context) > half ||
                savings.minWidth(context) > half) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [income, savings],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Expanded(child: income),
                  Expanded(child: savings),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Part of each card's key, which does not change with the language.
const _keys = {
  TransactionType.expense: 'expenses',
  TransactionType.income: 'income',
  TransactionType.savings: 'savings',
};

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.type,
    required this.label,
    required this.amount,
    required this.amountStyle,
    required this.icon,
    required this.background,
    required this.accent,
    this.incomeShare,
    this.note,
  });
  final TransactionType type;
  final String label;
  final String amount;
  final TextStyle? amountStyle;
  final IconData icon;
  final Color background;
  final Color accent;

  /// Expenses and a positive income, to compare them. Null hides the comparison.
  final (int, int)? incomeShare;

  /// A further line about the amount.
  final String? note;

  static const _padding = 16.0;
  static const _iconSize = 24.0;
  static const _iconGap = 4.0;

  /// The width that keeps the label and the amount on one line each.
  double minWidth(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    var content = math.max(
      _iconSize + _iconGap + textWidth(context, label, theme.titleMedium),
      textWidth(context, amount, amountStyle),
    );
    if (note case final note?) {
      content = math.max(content, textWidth(context, note, theme.bodyLarge));
    }
    // One extra pixel absorbs rounding.
    return content + 2 * _padding + 1;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final detailStyle = theme.textTheme.bodyLarge?.copyWith(color: accent);
    final heading = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: accent, size: _iconSize),
        const SizedBox(width: _iconGap),
        Flexible(
          child: Text(
            label,
            style: theme.textTheme.titleMedium?.copyWith(color: accent),
          ),
        ),
      ],
    );
    return Card(
      key: ValueKey('summary-${_keys[type]}'),
      margin: EdgeInsets.zero,
      color: background,
      child: Padding(
        padding: const EdgeInsets.all(_padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (incomeShare case (final spent, final income))
              // The badge moves below the label when both do not fit.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  heading,
                  Container(
                    key: const Key('income-share'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      context.l10n.percentOfIncome(
                        '${_percent(spent, income)}',
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              )
            else
              heading,
            const SizedBox(height: 4),
            Text(amount, style: amountStyle?.copyWith(color: accent)),
            if (incomeShare case (final spent, final income)) ...[
              const SizedBox(height: 8),
              // The badge already states the value.
              ExcludeSemantics(
                child: LinearProgressIndicator(
                  value: math.min(spent / income, 1),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                  color: accent,
                  backgroundColor: theme.colorScheme.surface,
                ),
              ),
            ],
            if (note case final note?) ...[
              if (incomeShare != null) const SizedBox(height: 8),
              Text(note, style: detailStyle),
            ],
          ],
        ),
      ),
    );
  }

  /// Rounded half up. BigInt prevents intermediate overflow.
  static BigInt _percent(int part, int whole) =>
      (BigInt.from(part) * BigInt.from(100) + BigInt.from(whole ~/ 2)) ~/
      BigInt.from(whole);
}
