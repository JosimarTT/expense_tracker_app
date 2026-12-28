import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_palette.dart';
import '../../../core/widgets/card_header.dart';
import '../../../core/widgets/text_width.dart';
import '../../budgets/domain/budget_calculator.dart';
import '../../budgets/domain/entities/budget_rule.dart';
import '../../transactions/domain/entities/financial_transaction.dart';
import '../../transactions/presentation/transaction_type_icon.dart';

class DashboardSummaryCard extends StatelessWidget {
  const DashboardSummaryCard({
    required this.summary,
    required this.money,
    super.key,
  });

  final BudgetSummary summary;
  final String Function(int) money;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = theme.extension<AppSemanticColors>()!;
    final expenses = _SummaryMetric(
      label: 'Expenses',
      amount: '-${money(summary.expenseMinor)}',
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
      amount: '+${money(summary.incomeMinor)}',
      amountStyle: theme.textTheme.titleLarge,
      icon: TransactionType.income.icon,
      background: semantic.incomeContainer,
      accent: semantic.onIncomeContainer,
    );
    final savings = _SummaryMetric(
      label: 'Savings',
      amount: money(summary.savingsMinor),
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

/// The Stats budget of one month: its actions, then one row per bucket.
class MonthlyBudgetCard extends StatelessWidget {
  const MonthlyBudgetCard({
    required this.rule,
    required this.summary,
    required this.money,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  /// Null when the month has no saved budget.
  final BudgetRule? rule;

  /// Null when the month's totals exceed the supported range.
  final BudgetSummary? summary;
  final String Function(int) money;

  /// Null when the editor does not support this budget's buckets.
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final summary = this.summary;
    return Card(
      key: const Key('monthly-budget'),
      margin: EdgeInsets.zero,
      child: Padding(
        // The header buttons' own padding completes the 16px right inset.
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CardHeader(
              title: 'Monthly budget',
              action: rule == null
                  ? null
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit monthly budget',
                          onPressed: onEdit,
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          tooltip: 'Delete budget',
                          onPressed: onDelete,
                          color: colors.error,
                          icon: const Icon(Icons.delete_outline_rounded),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (rule == null) ...[
                    const Text(
                      'No budget saved for this month. Set your allocation to see progress.',
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: onEdit,
                      child: const Text('Set monthly budget'),
                    ),
                  ] else ...[
                    const Text(
                      'Budget progress — full month, filters not applied.',
                    ),
                    if (onEdit == null) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'This rule has custom buckets. The current editor supports Needs/Wants/Savings only and will not overwrite it.',
                      ),
                    ],
                    if (summary != null) ...[
                      if (summary.incomeMinor == 0) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'No income this month. Budget limits are zero until income is recorded.',
                        ),
                      ],
                      for (final progress in summary.buckets) ...[
                        const SizedBox(height: 16),
                        if (progress.bucket.id == 'savings')
                          _savings(summary, progress)
                        else
                          _spending(progress, colors),
                      ],
                      if (!summary.buckets.any(
                        (b) => b.bucket.id == 'savings',
                      )) ...[
                        const SizedBox(height: 16),
                        _savings(summary, null),
                      ],
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _savings(BudgetSummary summary, BucketProgress? progress) =>
      SavingsProgressRow(
        savedMinor: summary.savingsMinor,
        progress: progress,
        incomeMinor: summary.incomeMinor,
        money: money,
      );

  Widget _spending(BucketProgress progress, ColorScheme colors) {
    final difference = progress.targetMinor - progress.spentMinor;
    return BudgetBucketRow(
      title:
          '${progress.bucket.name} · ${progress.bucket.allocationBps ~/ 100}%',
      status: progress.isOverBudget
          ? '${money(-difference)} over'
          : '${money(difference)} left',
      detail: '${money(progress.spentMinor)} of ${money(progress.targetMinor)}',
      value: progress.progress,
      barColor: progress.isOverBudget ? colors.error : null,
      semanticsLabel: '${progress.bucket.name} spending',
    );
  }
}

/// One Stats budget bucket: title and status, the progress bar, then detail.
class BudgetBucketRow extends StatelessWidget {
  const BudgetBucketRow({
    required this.title,
    required this.detail,
    this.barColor,
    this.status,
    this.value,
    this.semanticsLabel,
    super.key,
  });

  final String title;
  final String detail;

  /// Null uses the theme's primary color.
  final Color? barColor;

  /// What remains or exceeds, shown at the end of the title row.
  final String? status;

  /// Null hides the progress bar.
  final double? value;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          children: [
            Text(title, style: style),
            if (status case final status?)
              Text(status, style: style?.copyWith(fontWeight: FontWeight.w700)),
          ],
        ),
        if (value != null)
          LinearProgressIndicator(
            value: value,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
            color: barColor,
            semanticsLabel: semanticsLabel,
          ),
        Text(detail),
      ],
    );
  }
}

class SavingsProgressRow extends StatelessWidget {
  const SavingsProgressRow({
    required this.savedMinor,
    required this.progress,
    required this.incomeMinor,
    required this.money,
    super.key,
  });

  final int savedMinor;

  /// Null when the saved budget has no savings bucket.
  final BucketProgress? progress;
  final int incomeMinor;
  final String Function(int) money;

  @override
  Widget build(BuildContext context) {
    final semantic = Theme.of(context).extension<AppSemanticColors>()!;
    final savings = progress;
    final target = savings?.targetMinor ?? 0;
    final String? status;
    final String detail;
    if (target == 0) {
      final reason = savings == null
          ? 'This budget has no savings target'
          : incomeMinor == 0
          ? 'Record income to get a target'
          : 'The target is zero for this month';
      status = null;
      detail = '${money(savedMinor)} saved · $reason';
    } else {
      status = savedMinor < target
          ? '${money(target - savedMinor)} to go'
          : savedMinor == target
          ? 'Reached'
          : '${money(savedMinor - target)} extra';
      detail = '${money(savedMinor)} of ${money(target)}';
    }
    return BudgetBucketRow(
      title: savings == null
          ? 'Savings'
          : '${savings.bucket.name} · ${savings.bucket.allocationBps ~/ 100}%',
      status: status,
      detail: detail,
      value: target == 0 ? null : savings!.progress,
      barColor: semantic.onInfoContainer,
      semanticsLabel: 'Savings progress',
    );
  }
}

class DashboardEmptyState extends StatelessWidget {
  const DashboardEmptyState({
    required this.month,
    required this.onAdd,
    super.key,
  });
  final DateTime month;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => Card(
    key: const Key('dashboard-empty'),
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          SvgPicture.asset(
            'assets/images/mascot/welcome.svg',
            width: 140,
            height: 100,
            excludeFromSemantics: true,
          ),
          const SizedBox(height: 16),
          Text(
            'No transactions in ${DateFormat.MMMM().format(month)}!',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          const Text(
            'A fresh start for your money. Log your first coffee, grocery run, or paycheck to get started.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('Add first transaction'),
          ),
        ],
      ),
    ),
  );
}

class DashboardBottomBar extends StatelessWidget {
  const DashboardBottomBar({
    required this.selected,
    required this.onSelected,
    required this.onAdd,
    super.key,
  });
  final int selected;
  final ValueChanged<int> onSelected;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The Add button and its padding take 62; the tabs share the rest.
            final slot = (constraints.maxWidth - 62) / 4;
            final style = Theme.of(context).textTheme.labelSmall
                ?.copyWith(fontWeight: FontWeight.w700);
            final showLabels = _labels.every(
              (label) => textWidth(context, label, style) <= slot,
            );
            Widget tab(int index, String icon) =>
                _destination(context, index, icon, showLabels);
            return Row(
              children: [
                tab(0, 'home'),
                tab(1, 'transactions'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: SizedBox(
                    width: 54,
                    height: 54,
                    child: IconButton.filled(
                      key: const Key('add-transaction'),
                      tooltip: 'Add transaction',
                      onPressed: onAdd,
                      icon: const Icon(Icons.add, size: 28),
                    ),
                  ),
                ),
                tab(2, 'stats'),
                tab(3, 'profile'),
              ],
            );
          },
        ),
      ),
    ),
  );

  static const _labels = ['Home', 'Transactions', 'Stats', 'Profile'];

  Widget _destination(
    BuildContext context,
    int index,
    String icon,
    bool showLabel,
  ) {
    final label = _labels[index];
    final theme = Theme.of(context);
    final active = selected == index;
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            'assets/images/nav/$icon${active ? '_selected' : ''}.svg',
            width: 28,
            height: 28,
            theme: SvgTheme(currentColor: theme.colorScheme.onSurface),
            colorMapper: _AccentMapper(theme.colorScheme.primary),
            excludeFromSemantics: true,
          ),
          if (showLabel) ...[
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: active ? FontWeight.w700 : null,
              ),
            ),
          ],
        ],
      ),
    );
    return Expanded(
      child: Semantics(
        selected: active,
        button: true,
        label: label,
        child: InkWell(
          key: ValueKey('dashboard-tab-$index'),
          borderRadius: BorderRadius.circular(20),
          onTap: () => onSelected(index),
          child: showLabel
              ? content
              : Tooltip(
                  message: label,
                  excludeFromSemantics: true,
                  child: content,
                ),
        ),
      ),
    );
  }
}

/// Replaces the honey fill of the selected icons with the palette's accent.
@immutable
class _AccentMapper extends ColorMapper {
  const _AccentMapper(this.accent);

  final Color accent;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) => color == AppPalette.honey.primary ? accent : color;

  // Part of the picture cache key.
  @override
  bool operator ==(Object other) =>
      other is _AccentMapper && other.accent == accent;

  @override
  int get hashCode => accent.hashCode;
}
