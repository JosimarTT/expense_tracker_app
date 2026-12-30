import 'package:material_ui/material_ui.dart';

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
        const SectionHeader(title: 'Category limits'),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Full month, filters not applied.'),
                for (final limit in limits) ...[
                  const SizedBox(height: 16),
                  BudgetBucketRow(
                    title: limit.category.name,
                    status: limit.isOverLimit
                        ? '${formatAmount(-limit.leftMinor)} over'
                        : '${formatAmount(limit.leftMinor)} left',
                    detail:
                        '${formatAmount(limit.spentMinor)} of '
                        '${formatAmount(BigInt.from(limit.limitMinor))}',
                    value: limit.progress,
                    barColor: limit.isOverLimit ? colors.error : null,
                    semanticsLabel: '${limit.category.name} spending',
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
