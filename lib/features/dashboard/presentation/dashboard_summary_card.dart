import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/text_width.dart';
import '../../budgets/domain/budget_calculator.dart';
import '../../transactions/domain/entities/financial_transaction.dart';
import '../../transactions/presentation/transaction_type_icon.dart';

class DashboardSummaryCard extends StatelessWidget {
  const DashboardSummaryCard({
    required this.summary,
    required this.formatAmount,
    super.key,
  });

  final BudgetSummary summary;
  final String Function(int) formatAmount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = theme.extension<AppSemanticColors>()!;
    final expenses = _SummaryMetric(
      label: 'Expenses',
      amount: '-${formatAmount(summary.expenseMinor)}',
      amountStyle: theme.textTheme.headlineMedium,
      icon: TransactionType.expense.icon,
      background: semantic.expenseContainer,
      accent: semantic.onExpenseContainer,
      incomeShare: summary.incomeMinor > 0
          ? (summary.expenseMinor, summary.incomeMinor)
          : null,
    );
    final income = _SummaryMetric(
      label: 'Income',
      amount: '+${formatAmount(summary.incomeMinor)}',
      amountStyle: theme.textTheme.titleLarge,
      icon: TransactionType.income.icon,
      background: semantic.incomeContainer,
      accent: semantic.onIncomeContainer,
    );
    final savings = _SummaryMetric(
      label: 'Savings',
      amount: formatAmount(summary.savingsMinor),
      amountStyle: theme.textTheme.titleLarge,
      icon: TransactionType.savings.icon,
      background: semantic.infoContainer,
      accent: semantic.onInfoContainer,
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
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(child: income),
                Expanded(child: savings),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.amount,
    required this.amountStyle,
    required this.icon,
    required this.background,
    required this.accent,
    this.incomeShare,
  });
  final String label;
  final String amount;
  final TextStyle? amountStyle;
  final IconData icon;
  final Color background;
  final Color accent;

  /// Expenses and a positive income, to compare them. Null hides the comparison.
  final (int, int)? incomeShare;

  static const _padding = 16.0;
  static const _iconSize = 24.0;
  static const _iconGap = 4.0;

  /// The width that keeps the label and the amount on one line each.
  double minWidth(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.titleMedium;
    final content = math.max(
      _iconSize + _iconGap + textWidth(context, label, labelStyle),
      textWidth(context, amount, amountStyle),
    );
    // One extra pixel absorbs rounding.
    return content + 2 * _padding + 1;
  }

  @override
  Widget build(BuildContext context) => Card(
    key: ValueKey('summary-${label.toLowerCase()}'),
    margin: EdgeInsets.zero,
    color: background,
    child: Padding(
      padding: const EdgeInsets.all(_padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: _iconSize),
              const SizedBox(width: _iconGap),
              Flexible(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (incomeShare case (final spent, final income)) ...[
            // The percentage moves below the amount when both do not fit.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(amount, style: amountStyle?.copyWith(color: accent)),
                Text(
                  '${_percent(spent, income)}% of income',
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: accent),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // The text above already states the value.
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: math.min(spent / income, 1),
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
                color: accent,
                backgroundColor: Theme.of(context).colorScheme.surface,
              ),
            ),
          ] else
            Text(amount, style: amountStyle?.copyWith(color: accent)),
        ],
      ),
    ),
  );

  /// Rounded half up. BigInt prevents intermediate overflow.
  static BigInt _percent(int part, int whole) =>
      (BigInt.from(part) * BigInt.from(100) + BigInt.from(whole ~/ 2)) ~/
      BigInt.from(whole);
}
