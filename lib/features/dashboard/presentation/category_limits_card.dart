import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/section_header.dart';
import '../../budgets/domain/category_limit.dart';
import 'monthly_budget_card.dart';

/// The Stats card of one month's category limits, one row per category.
class CategoryLimitsCard extends StatelessWidget {
  const CategoryLimitsCard({
    required this.limits,
    required this.formatAmount,
    super.key,
  });

  final List<CategoryLimitProgress> limits;
  final String Function(BigInt) formatAmount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      key: const Key('category-limits'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: context.l10n.categoryLimits),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, limit) in limits.indexed) ...[
                  if (index > 0) const SizedBox(height: 16),
                  BudgetBucketRow(
                    title: limit.category.name,
                    status: limit.isOverLimit
                        ? context.l10n.amountOver(
                            formatAmount(-limit.leftMinor),
                          )
                        : context.l10n.amountLeft(
                            formatAmount(limit.leftMinor),
                          ),
                    detail: context.l10n.amountOf(
                      formatAmount(limit.spentMinor),
                      formatAmount(BigInt.from(limit.limitMinor)),
                    ),
                    value: limit.progress,
                    barColor: limit.isOverLimit ? colors.error : null,
                    semanticsLabel: context.l10n.spendingOf(
                      limit.category.name,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
