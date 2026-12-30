import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/text_width.dart';
import '../../profiles/domain/category_options.dart';
import '../../transactions/domain/financial_transaction.dart';
import '../../transactions/domain/transaction_filter.dart';
import '../domain/spending_analytics.dart';
import '../../profiles/domain/category.dart';
import 'type_filter_pills.dart';

class SpendingOverview extends StatelessWidget {
  const SpendingOverview({
    required this.analytics,
    required this.categories,
    required this.formatAmount,
    this.title = 'Spending overview',
    this.compact = false,
    this.onShowAll,
    super.key,
  });

  final SpendingAnalytics analytics;
  final List<TransactionCategory> categories;
  final String Function(BigInt) formatAmount;
  final String title;
  final bool compact;
  final VoidCallback? onShowAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sorted = analytics.categoryMinor.entries.toList()
      ..sort((a, b) {
        final amount = b.value.compareTo(a.value);
        return amount != 0 ? amount : a.key.compareTo(b.key);
      });
    final grouped = compact && sorted.length > 5;
    final entries = <MapEntry<String?, BigInt>>[
      for (final entry in grouped ? sorted.take(4) : sorted)
        MapEntry(entry.key, entry.value),
      if (grouped)
        MapEntry(
          null,
          sorted
              .skip(4)
              .fold(BigInt.zero, (total, entry) => total + entry.value),
        ),
    ];
    final names = {
      for (final category in categories) category.id: category.name,
    };
    final colors = {
      for (final category in categories) category.id: Color(category.colorArgb),
    };
    String name(MapEntry<String?, BigInt> entry) =>
        entry.key == null ? 'Other' : names[entry.key] ?? entry.key!;
    Color color(int index) => entries[index].key == null
        ? (theme.brightness == Brightness.dark
              ? AppColors.darkTextMuted
              : AppColors.chartOther)
        : colors[entries[index].key] ??
              const Color(CategoryOptions.neutralColor);
    final otherDescription = grouped
        ? 'Other: ${sorted.length - 4} categories. '
              '${sorted.skip(4).map((entry) => names[entry.key] ?? entry.key).join(', ')}'
        : '';
    final legendStyle = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurface,
    );
    final percentageWidth = textWidth(context, '100%', legendStyle) + 4;
    final amountWidth = entries.fold<double>(0, (width, entry) {
      final measured = textWidth(
        context,
        formatAmount(entry.value),
        legendStyle,
      );
      return measured > width ? measured : width;
    });
    bool amountsFitColumn(double legendWidth) =>
        amountWidth + 8 <= (legendWidth - percentageWidth) * 0.65;
    Widget nameCell(int index) => Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color(index),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: InkWell(
            onTap: entries[index].key == null ? onShowAll : null,
            child: Tooltip(
              message: entries[index].key == null
                  ? otherDescription
                  : name(entries[index]),
              excludeFromSemantics: true,
              triggerMode: entries[index].key == null
                  ? TooltipTriggerMode.longPress
                  : TooltipTriggerMode.tap,
              child: Text(
                name(entries[index]),
                semanticsLabel: entries[index].key == null
                    ? '$otherDescription. Open Stats for the full breakdown.'
                    : null,
                key: ValueKey('legend-category-${entries[index].key}'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.left,
                style: legendStyle,
              ),
            ),
          ),
        ),
      ],
    );
    Widget amountCell(int index, TextAlign align) => Text(
      formatAmount(entries[index].value),
      key: ValueKey('legend-amount-${entries[index].key}'),
      textAlign: align,
      style: legendStyle,
    );
    Widget percentageCell(int index) => Text(
      '${(entries[index].value / analytics.expenseMinor * 100).round()}%',
      key: ValueKey('legend-percentage-${entries[index].key}'),
      textAlign: TextAlign.right,
      style: legendStyle,
    );
    final legend = LayoutBuilder(
      builder: (context, constraints) {
        if (!amountsFitColumn(constraints.maxWidth)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < entries.length; index++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: nameCell(index)),
                          const SizedBox(width: 8),
                          percentageCell(index),
                        ],
                      ),
                      amountCell(index, TextAlign.left),
                    ],
                  ),
                ),
            ],
          );
        }
        return Table(
          columnWidths: {
            0: const FlexColumnWidth(),
            1: FixedColumnWidth(amountWidth + 8),
            2: FixedColumnWidth(percentageWidth),
          },
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            for (var index = 0; index < entries.length; index++)
              TableRow(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: nameCell(index),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    child: amountCell(index, TextAlign.center),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: percentageCell(index),
                  ),
                ],
              ),
          ],
        );
      },
    );
    final chartSize = compact ? 112.0 : 140.0;
    final centerRadius = compact ? 34.0 : 44.0;
    final centerWidth = compact ? 60.0 : 80.0;
    final totalStyle = theme.textTheme.labelLarge;
    final totalFits =
        textWidth(context, formatAmount(analytics.expenseMinor), totalStyle) <=
            centerWidth &&
        MediaQuery.textScalerOf(context).scale(16) <= 20;
    final chart = SizedBox(
      height: chartSize,
      width: chartSize,
      child: Semantics(
        container: true,
        label:
            'Total expenses: ${formatAmount(analytics.expenseMinor)}. Category breakdown follows.',
        child: ExcludeSemantics(
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                duration: Duration.zero,
                PieChartData(
                  centerSpaceRadius: centerRadius,
                  sectionsSpace: 2,
                  pieTouchData: PieTouchData(enabled: false),
                  sections: [
                    for (var index = 0; index < entries.length; index++)
                      PieChartSectionData(
                        value:
                            entries[index].value / analytics.expenseMinor * 100,
                        color: color(index),
                        radius: compact ? 20 : 24,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              SizedBox(
                width: centerWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (totalFits) ...[
                      Text(
                        formatAmount(analytics.expenseMinor),
                        textAlign: TextAlign.center,
                        style: totalStyle,
                      ),
                      const Text('Total', textAlign: TextAlign.center),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    // Stats states the total in its own card above.
    final showTotal = compact && (!totalFits || entries.isEmpty);
    final content = Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showTotal) ...[
              Text('Total expenses: ${formatAmount(analytics.expenseMinor)}'),
              const SizedBox(height: 16),
            ],
            if (entries.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  analytics.periodLabel == null
                      ? 'No expenses this month. Your category breakdown will appear here.'
                      : 'No expenses in this period. Your category breakdown will appear here.',
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth <
                          chartSize +
                              12 +
                              (compact ? 48 : 100) +
                              amountWidth +
                              8 +
                              percentageWidth ||
                      !amountsFitColumn(
                        constraints.maxWidth - chartSize - 12,
                      ) ||
                      MediaQuery.textScalerOf(context).scale(16) > 22) {
                    return Column(
                      children: [
                        Center(child: chart),
                        const SizedBox(height: 16),
                        legend,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      chart,
                      const SizedBox(width: 12),
                      Expanded(child: legend),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
    return Column(
      key: const Key('spending-overview'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: title),
        content,
      ],
    );
  }
}

class ExpenseStatsCard extends StatelessWidget {
  const ExpenseStatsCard({
    required this.analytics,
    required this.formatAmount,
    super.key,
  });
  final SpendingAnalytics analytics;
  final String Function(BigInt) formatAmount;

  @override
  Widget build(BuildContext context) {
    final change = analytics.changePercent;
    final theme = Theme.of(context);
    return Card(
      key: const Key('expense-stats'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total expenses', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    formatAmount(analytics.expenseMinor),
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    !analytics.comparePreviousMonth
                        ? 'Expenses in the selected period.'
                        : change == null
                        ? 'No expenses recorded in the previous month to compare.'
                        : '${change > 0
                                  ? 'Up'
                                  : change < 0
                                  ? 'Down'
                                  : 'Unchanged'} '
                              '${change.abs().toStringAsFixed(1)}% vs previous month (full month).',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ExcludeSemantics(
              child: SvgPicture.asset(
                'assets/images/mascot/piggy_bank.svg',
                width: 96,
                height: 72,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SpendingTrendChart extends StatelessWidget {
  const SpendingTrendChart({
    required this.analytics,
    required this.formatAmount,
    this.type = TransactionType.expense,
    this.onTypeSelected,
    super.key,
  });
  final SpendingAnalytics analytics;
  final String Function(BigInt) formatAmount;
  final TransactionType type;

  /// Null hides the type pills.
  final ValueChanged<TransactionType>? onTypeSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = theme.extension<AppSemanticColors>()!;
    final frequency = switch (analytics.granularity) {
      PeriodGranularity.day => 'Daily',
      PeriodGranularity.week => 'Weekly',
      PeriodGranularity.month => 'Monthly',
      PeriodGranularity.year => 'Yearly',
    };
    final periodFormat = analytics.granularity == PeriodGranularity.year
        ? DateFormat.y()
        : DateFormat.yMMMd();
    final (noun, highest, record, line, fill) = switch (type) {
      TransactionType.expense => (
        'expenses',
        'spending',
        'an expense',
        semantic.expense,
        semantic.expenseContainer,
      ),
      TransactionType.income => (
        'income',
        'income',
        'income',
        semantic.income,
        semantic.incomeContainer,
      ),
      TransactionType.savings => (
        'savings',
        'savings',
        'savings',
        semantic.info,
        semantic.infoContainer,
      ),
    };
    final amounts = analytics.periodAmounts(type);
    final max = amounts.fold(BigInt.zero, (a, b) => a > b ? a : b);
    final descriptions = [
      for (var index = 0; index < amounts.length; index++)
        if (amounts[index] > BigInt.zero)
          '${periodFormat.format(analytics.periodStart(index))}: ${formatAmount(amounts[index])}',
    ];
    // Label ticks count from the first period: weekly steps for daily trends
    // longer than a week, about four steps for the other granularities.
    final count = amounts.length;
    final labelInterval = analytics.granularity == PeriodGranularity.day
        ? (count > 7 ? 7 : 1)
        : (count / 4).ceil().clamp(1, double.infinity).toInt();
    final content = Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (onTypeSelected != null) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in const [
                    TransactionType.expense,
                    TransactionType.income,
                    TransactionType.savings,
                  ])
                    TransactionTypePill(
                      type: option,
                      selected: option == type,
                      onSelected: () => onTypeSelected!(option),
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            if (max == BigInt.zero)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'Record $record to see your ${frequency.toLowerCase()} trend.',
                ),
              )
            else ...[
              Text(
                'Highest ${frequency.toLowerCase()} $highest: ${formatAmount(max)}',
              ),
              const SizedBox(height: 12),
              Semantics(
                container: true,
                label: '$frequency $noun. ${descriptions.join('. ')}',
                child: ExcludeSemantics(
                  child: SizedBox(
                    height: 180,
                    child: LineChart(
                      duration: Duration.zero,
                      LineChartData(
                        minX: 1,
                        maxX: count < 2 ? 2 : count.toDouble(),
                        minY: 0,
                        maxY: 1,
                        baselineX: 1,
                        borderData: FlBorderData(show: false),
                        gridData: const FlGridData(show: false),
                        titlesData: FlTitlesData(
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: labelInterval.toDouble(),
                              reservedSize:
                                  MediaQuery.textScalerOf(context).scale(20) +
                                  8,
                              getTitlesWidget: (value, meta) => Text(
                                // The chart also asks for the last value, even
                                // off step, where it would crowd its neighbor.
                                value < 1 ||
                                        value > count ||
                                        (value - 1) % labelInterval != 0
                                    ? ''
                                    : analytics.granularity ==
                                          PeriodGranularity.day
                                    ? '${analytics.periodStart(value.toInt() - 1).day}'
                                    : (switch (analytics.granularity) {
                                        PeriodGranularity.year =>
                                          DateFormat.y(),
                                        PeriodGranularity.month =>
                                          DateFormat.yMMM(),
                                        _ => DateFormat.MMMd(),
                                      }).format(
                                        analytics.periodStart(
                                          value.toInt() - 1,
                                        ),
                                      ),
                                style: theme.textTheme.labelSmall,
                              ),
                            ),
                          ),
                        ),
                        lineTouchData: LineTouchData(
                          touchTooltipData: LineTouchTooltipData(
                            fitInsideHorizontally: true,
                            getTooltipItems: (spots) => [
                              for (final spot in spots)
                                LineTooltipItem(
                                  '${periodFormat.format(analytics.periodStart(spot.x.toInt() - 1))}\n${formatAmount(amounts[spot.x.toInt() - 1])}',
                                  TextStyle(color: theme.colorScheme.onSurface),
                                ),
                            ],
                            getTooltipColor: (_) => theme.colorScheme.surface,
                          ),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: [
                              for (var index = 0; index < count; index++)
                                FlSpot(index + 1.0, amounts[index] / max),
                            ],
                            color: line,
                            barWidth: 2,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(show: true, color: fill),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
    return Column(
      key: const Key('spending-trend'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: '$frequency trend'),
        content,
      ],
    );
  }
}
