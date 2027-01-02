import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/section_header.dart';
import '../../budgets/domain/budget_calculator.dart';
import '../../budgets/domain/budget_rule.dart';
import '../../budgets/presentation/bucket_name.dart';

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

  /// The month's own budget or the earlier one in use. Null without either.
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
    return Column(
      key: const Key('monthly-budget'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: context.l10n.monthlyBudget,
          action: rule == null
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: context.l10n.editBudget,
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: context.l10n.deleteBudget,
                      onPressed: onDelete,
                      color: colors.error,
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                ),
        ),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (rule == null) ...[
                  Text(context.l10n.noBudget),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: onEdit,
                    child: Text(context.l10n.setBudget),
                  ),
                ] else ...[
                  if (onEdit == null) Text(context.l10n.customBuckets),
                  if (summary != null) ...[
                    if (summary.incomeMinor == 0) ...[
                      const SizedBox(height: 8),
                      Text(context.l10n.addIncome),
                    ],
                    for (final progress in summary.buckets) ...[
                      const SizedBox(height: 16),
                      if (progress.bucket.id == 'savings')
                        _savings(summary, progress)
                      else
                        _spending(context.l10n, summary, progress, colors),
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
        ),
      ],
    );
  }

  Widget _savings(BudgetSummary summary, BucketProgress? progress) =>
      SavingsProgressRow(
        savedMinor: summary.savingsMinor,
        progress: progress,
        incomeMinor: summary.incomeMinor,
        formatAmount: formatAmount,
      );

  Widget _spending(
    AppLocalizations l10n,
    BudgetSummary summary,
    BucketProgress progress,
    ColorScheme colors,
  ) {
    final name = bucketName(l10n, progress.bucket);
    final title = '$name · ${progress.bucket.allocationBps ~/ 100}%';
    // Limits are unknown until income is recorded, so nothing is over yet.
    if (summary.incomeMinor == 0) {
      return BudgetBucketRow(
        title: title,
        detail: l10n.amountSpent(formatAmount(progress.spentMinor)),
      );
    }
    final difference = progress.targetMinor - progress.spentMinor;
    return BudgetBucketRow(
      title: title,
      status: progress.isOverBudget
          ? l10n.amountOver(formatAmount(-difference))
          : l10n.amountLeft(formatAmount(difference)),
      detail: l10n.amountOf(
        formatAmount(progress.spentMinor),
        formatAmount(progress.targetMinor),
      ),
      value: progress.progress,
      barColor: progress.isOverBudget ? colors.error : null,
      semanticsLabel: l10n.spendingOf(name),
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
    final l10n = context.l10n;
    final savings = progress;
    final target = savings?.targetMinor ?? 0;
    final String? status;
    final String detail;
    if (target == 0) {
      final reason = savings == null
          ? l10n.noSavingsTarget
          : incomeMinor == 0
          ? l10n.recordIncome
          : l10n.zeroTarget;
      status = null;
      detail = l10n.savedNoTarget(formatAmount(savedMinor), reason);
    } else {
      status = savedMinor < target
          ? l10n.toGo(formatAmount(target - savedMinor))
          : savedMinor == target
          ? l10n.reached
          : l10n.extra(formatAmount(savedMinor - target));
      detail = l10n.amountOf(formatAmount(savedMinor), formatAmount(target));
    }
    return BudgetBucketRow(
      title: savings == null
          ? l10n.savingsLabel
          : '${bucketName(l10n, savings.bucket)} · ${savings.bucket.allocationBps ~/ 100}%',
      status: status,
      detail: detail,
      value: target == 0 ? null : savings!.progress,
      barColor: semantic.onInfoContainer,
      semanticsLabel: l10n.savingsProgress,
    );
  }
}
