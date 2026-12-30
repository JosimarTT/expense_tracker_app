import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/card_header.dart';
import '../../budgets/domain/budget_calculator.dart';
import '../../budgets/domain/budget_rule.dart';

/// The Stats budget of one month: its actions, then one row per bucket.
class MonthlyBudgetCard extends StatelessWidget {
  const MonthlyBudgetCard({
    required this.rule,
    required this.summary,
    required this.formatAmount,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  /// Null when the month has no saved budget.
  final BudgetRule? rule;

  /// Null when the month's totals exceed the supported range.
  final BudgetSummary? summary;
  final String Function(int) formatAmount;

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
        formatAmount: formatAmount,
      );

  Widget _spending(BucketProgress progress, ColorScheme colors) {
    final difference = progress.targetMinor - progress.spentMinor;
    return BudgetBucketRow(
      title:
          '${progress.bucket.name} · ${progress.bucket.allocationBps ~/ 100}%',
      status: progress.isOverBudget
          ? '${formatAmount(-difference)} over'
          : '${formatAmount(difference)} left',
      detail:
          '${formatAmount(progress.spentMinor)} of ${formatAmount(progress.targetMinor)}',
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
    this.note,
    super.key,
  });

  final String title;
  final String detail;

  /// A further line under the detail.
  final String? note;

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
        if (note case final note?) Text(note),
      ],
    );
  }
}

class SavingsProgressRow extends StatelessWidget {
  const SavingsProgressRow({
    required this.savedMinor,
    required this.progress,
    required this.incomeMinor,
    required this.formatAmount,
    super.key,
  });

  final int savedMinor;

  /// Null when the saved budget has no savings bucket.
  final BucketProgress? progress;
  final int incomeMinor;
  final String Function(int) formatAmount;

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
      detail = '${formatAmount(savedMinor)} saved · $reason';
    } else {
      status = savedMinor < target
          ? '${formatAmount(target - savedMinor)} to go'
          : savedMinor == target
          ? 'Reached'
          : '${formatAmount(savedMinor - target)} extra';
      detail = '${formatAmount(savedMinor)} of ${formatAmount(target)}';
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
