import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/money/minor_units.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/message_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../profiles/domain/profile.dart';
import '../../transactions/domain/transaction_filter.dart';
import '../../transactions/presentation/transaction_scope_provider.dart';
import '../domain/spending_analytics.dart';
import 'spending_charts.dart';
import 'stats_providers.dart';
import 'transaction_filter_sheet.dart';
import '../../profiles/domain/category.dart';

class StatsAnalyticsPanel extends ConsumerStatefulWidget {
  const StatsAnalyticsPanel({
    super.key,
    required this.profile,
    required this.categories,
    required this.formatAmount,
  });

  final LocalProfile profile;
  final List<TransactionCategory> categories;
  final String Function(BigInt) formatAmount;

  @override
  ConsumerState<StatsAnalyticsPanel> createState() =>
      _StatsAnalyticsPanelState();
}

class _StatsAnalyticsPanelState extends ConsumerState<StatsAnalyticsPanel> {
  SpendingAnalytics? _lastAnalytics;
  TransactionTotals? _lastTotals;
  TransactionFilter? _lastFilter;
  LocalProfile get profile => widget.profile;
  List<TransactionCategory> get categories => widget.categories;
  String Function(BigInt) get formatAmount => widget.formatAmount;

  @override
  Widget build(BuildContext context) {
    final scope = ref.watch(transactionScopeProvider(profile.id));
    final filter = scope.rangedFilter;
    final key = (profileId: profile.id, filter: filter);
    final totals = ref.watch(statsTotalsProvider(key));
    final rangeStart = filter.start ?? totals.asData?.value.firstOccurredAt;
    final last = totals.asData?.value.lastOccurredAt?.toLocal();
    final rangeEnd =
        filter.end ??
        (last == null ? null : DateTime(last.year, last.month, last.day + 1));
    // Until the totals load, an open range may span centuries.
    final granularity = rangeStart == null || rangeEnd == null
        ? (totals.hasValue ? PeriodGranularity.month : PeriodGranularity.year)
        : PeriodGranularity.suggest(rangeStart, rangeEnd);
    final trendKey = (
      profileId: profile.id,
      filter: filter,
      granularity: granularity,
    );
    final categoryTotals = ref.watch(statsCategoriesProvider(key));
    final periods = ref.watch(statsPeriodsProvider(trendKey));
    final isMonth = scope.dates.mode == DateRangeMode.month;
    final month = scope.dates.month ?? scope.dates.start ?? DateTime.now();
    final previousKey = (
      profileId: profile.id,
      filter: filter.withRange(
        DateTime(month.year, month.month - 1),
        DateTime(month.year, month.month),
      ),
    );
    final previous = isMonth
        ? ref.watch(statsTotalsProvider(previousKey))
        : null;
    if (totals.hasError ||
        categoryTotals.hasError ||
        periods.hasError ||
        (previous?.hasError ?? false)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Could not load statistics. Try again.'),
          TextButton(
            onPressed: () {
              ref.invalidate(statsTotalsProvider(key));
              ref.invalidate(statsCategoriesProvider(key));
              ref.invalidate(statsPeriodsProvider(trendKey));
              if (isMonth) ref.invalidate(statsTotalsProvider(previousKey));
            },
            child: const Text('Retry statistics'),
          ),
        ],
      );
    }
    if (!totals.hasValue ||
        !categoryTotals.hasValue ||
        !periods.hasValue ||
        (isMonth && !previous!.hasValue)) {
      if (_lastAnalytics != null) {
        return _content(
          context,
          _lastAnalytics!,
          _lastTotals!,
          _lastFilter!,
          isMonth,
        );
      }
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final analytics = SpendingAnalytics.aggregated(
      month: month,
      totals: totals.requireValue,
      categories: categoryTotals.requireValue,
      periods: periods.requireValue,
      granularity: granularity,
      periodLabel: isMonth ? null : dateScopeLabel(scope.dates),
      comparePreviousMonth: isMonth,
      previousExpense: previous?.requireValue.expense,
    );
    final rangeTotals = totals.requireValue;
    _lastAnalytics = analytics;
    _lastTotals = rangeTotals;
    _lastFilter = filter;
    return _content(context, analytics, rangeTotals, filter, isMonth);
  }

  Widget _content(
    BuildContext context,
    SpendingAnalytics analytics,
    TransactionTotals rangeTotals,
    TransactionFilter filter,
    bool isMonth,
  ) {
    final filterType = filter.type;
    final semantic = Theme.of(context).extension<AppSemanticColors>()!;
    final canShowSummary = [
      rangeTotals.income,
      rangeTotals.expense,
      rangeTotals.savings,
      rangeTotals.remaining,
    ].every((amount) => amount.abs() <= maxMinorUnitsBig);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExpenseStatsCard(analytics: analytics, formatAmount: formatAmount),
        const SizedBox(height: 12),
        SpendingOverview(
          title: 'Expenses by category',
          analytics: analytics,
          categories: categories,
          formatAmount: formatAmount,
        ),
        const SizedBox(height: 12),
        // A type filter leaves the other trends empty, so it decides the type.
        SpendingTrendChart(
          analytics: analytics,
          formatAmount: formatAmount,
          type: filterType ?? ref.watch(trendTypeProvider(profile.id)),
          onTypeSelected: filterType != null
              ? null
              : ref.read(trendTypeProvider(profile.id).notifier).select,
        ),
        const SizedBox(height: 16),
        Card(
          color: semantic.incomeContainer,
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                SvgPicture.asset(
                  'assets/images/mascot/wave.svg',
                  width: 60,
                  height: 48,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    analytics.expenseCount == 0
                        ? 'A fresh start. Record an expense to discover your spending patterns.'
                        : '${analytics.expenseCount} ${analytics.expenseCount == 1 ? 'expense' : 'expenses'} recorded ${isMonth ? 'this month' : 'in this period'}. Every entry helps you see the bigger picture.',
                  ),
                ),
              ],
            ),
          ),
        ),
        if (canShowSummary) ...[
          const SizedBox(height: 12),
          Column(
            key: const Key('monthly-summary'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(
                title:
                    '${isMonth ? 'Monthly' : 'Period'} summary (${profile.currencyCode})',
              ),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Income: ${formatAmount(rangeTotals.income)}'),
                      Text('Expenses: ${formatAmount(rangeTotals.expense)}'),
                      if (rangeTotals.expenseFromSavings > BigInt.zero)
                        Text(
                          'Paid from savings: ${formatAmount(rangeTotals.expenseFromSavings)}',
                        ),
                      Text('Savings: ${formatAmount(rangeTotals.savings)}'),
                      const SizedBox(height: 8),
                      // Filtered totals would give a wrong remainder.
                      if (filter.matchesAllEntries) ...[
                        const Text('Remaining to allocate'),
                        Text(
                          formatAmount(rangeTotals.remaining),
                          key: const Key('remaining-amount'),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ] else
                        Text(
                          'Clear type, category and search filters to see what remains to allocate.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ] else if (!isMonth) ...[
          const SizedBox(height: 16),
          const MessageCard(
            'Period totals exceed the supported range. Narrow your filters to calculate totals.',
          ),
        ],
        if (!isMonth) ...[
          const SizedBox(height: 16),
          const MessageCard('Budget targets are available in Month view only.'),
        ],
      ],
    );
  }
}
