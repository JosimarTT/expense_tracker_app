import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/text_width.dart';
import '../../profiles/domain/category_options.dart';
import '../../transactions/domain/financial_transaction.dart';
import '../../transactions/domain/transaction_filter.dart';
import '../../transactions/presentation/transaction_type_icon.dart';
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
    // A word wider than the column would break in the middle, so such a name
    // keeps one line and its ellipsis.
    bool wordsFit(String label, double width) => label
        .split(' ')
        .every((word) => textWidth(context, word, legendStyle) <= width);
    // The column width includes the dot and its gap.
    Widget nameCell(int index, double columnWidth) => Row(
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
                maxLines: wordsFit(name(entries[index]), columnWidth - 12)
                    ? 2
                    : 1,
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
    Widget percentageCell(int index) {
      final percent = (entries[index].value / analytics.expenseMinor * 100)
          .round();
      return Text(
        percent == 0 ? '<1%' : '$percent%',
        key: ValueKey('legend-percentage-${entries[index].key}'),
        textAlign: TextAlign.right,
        style: legendStyle,
      );
    }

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
                          Expanded(
                            child: nameCell(
                              index,
                              constraints.maxWidth - percentageWidth - 8,
                            ),
                          ),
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
                    child: nameCell(
                      index,
                      constraints.maxWidth - amountWidth - 8 - percentageWidth,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    child: amountCell(index, TextAlign.right),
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
    // The center stays empty: the cards above give the total.
    final chart = SizedBox(
      height: chartSize,
      width: chartSize,
      child: Semantics(
        container: true,
        label:
            'Total expenses: ${formatAmount(analytics.expenseMinor)}. Category breakdown follows.',
        child: ExcludeSemantics(
          child: PieChart(
            duration: Duration.zero,
            PieChartData(
              centerSpaceRadius: centerRadius,
              sectionsSpace: 2,
              pieTouchData: PieTouchData(enabled: false),
              sections: [
                for (var index = 0; index < entries.length; index++)
                  PieChartSectionData(
                    value: entries[index].value / analytics.expenseMinor * 100,
                    color: color(index),
                    radius: compact ? 20 : 24,
                    showTitle: false,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    final content = Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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

  String get _comparison {
    if (!analytics.comparePreviousMonth) {
      return 'Expenses in the selected period.';
    }
    final percent = analytics.changePercent?.abs();
    final times = analytics.changeTimes;
    if (percent == null || times == null) {
      return 'No expenses recorded in the previous month to compare.';
    }
    // A percentage this large is hard to read.
    if (times >= BigInt.from(10)) {
      return '${times}x the previous month.';
    }
    final difference = analytics.expenseMinor.compareTo(
      analytics.previousExpenseMinor,
    );
    if (difference == 0) return 'Unchanged vs previous month.';
    return '${difference > 0 ? 'Up' : 'Down'} '
        '${percent == BigInt.zero ? '<1' : percent}% '
        'vs previous month.';
  }

  @override
  Widget build(BuildContext context) {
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
                    _comparison,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ExcludeSemantics(
              child: Image.asset(
                'assets/images/mascot/llamita_saving.webp',
                width: 96,
                height: 96,
                filterQuality: FilterQuality.medium,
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
    required this.today,
    this.type = TransactionType.expense,
    this.onTypeSelected,
    super.key,
  });
  final SpendingAnalytics analytics;
  final String Function(BigInt) formatAmount;

  /// The lines stop here, so a running period does not look flat.
  final DateTime today;

  /// Null shows every type on one shared scale.
  final TransactionType? type;

  /// Null hides the type pills.
  final ValueChanged<TransactionType?>? onTypeSelected;

  static const _types = [
    TransactionType.expense,
    TransactionType.income,
    TransactionType.savings,
  ];

  /// Dash and gap lengths that tell the lines apart without color. Null is
  /// solid.
  static List<int>? _dashes(TransactionType type) => switch (type) {
    TransactionType.expense => null,
    TransactionType.income => const [8, 4],
    TransactionType.savings => const [2, 4],
  };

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
    // Fills would hide the lines behind them, so All has none.
    final (noun, record, fill) = switch (type) {
      TransactionType.expense => (
        'expenses',
        'an expense',
        semantic.expenseContainer,
      ),
      TransactionType.income => ('income', 'income', semantic.incomeContainer),
      TransactionType.savings => ('savings', 'savings', semantic.infoContainer),
      null => ('expenses, income and savings', 'a transaction', null),
    };
    final series = [
      for (final option in type == null ? _types : [type!])
        () {
          final amounts = analytics.periodAmounts(option);
          var sum = BigInt.zero;
          return (
            type: option,
            amounts: amounts,
            totals: [for (final amount in amounts) sum += amount],
          );
        }(),
    ];
    final count = series.first.amounts.length;
    BigInt totalOf(List<BigInt> totals) =>
        totals.isEmpty ? BigInt.zero : totals.last;
    // Totals only grow, so the largest last one sets the scale.
    final max = series.fold(BigInt.zero, (highest, line) {
      final total = totalOf(line.totals);
      return total > highest ? total : highest;
    });
    // Points run through today, or through a later period that has an entry.
    var shown = 0;
    for (var index = 0; index < count; index++) {
      if (!analytics.periodStart(index).isAfter(today) ||
          series.any((line) => line.amounts[index] > BigInt.zero)) {
        shown = index + 1;
      }
    }
    String label(TransactionType option) =>
        type == null ? '${option.label} ' : '';
    final descriptions = [
      for (var index = 0; index < count; index++)
        if (series.any((line) => line.amounts[index] > BigInt.zero))
          '${periodFormat.format(analytics.periodStart(index))}: ${[for (final line in series)
            if (line.amounts[index] > BigInt.zero) '${label(line.type)}${formatAmount(line.amounts[index])}'].join(', ')}',
    ];
    // Label ticks count from the first period: weekly steps for daily trends
    // longer than a week, about four steps for the other granularities.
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
                  for (final option in const [null, ..._types])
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
              const Text('Running total'),
              for (final line in series) ...[
                const SizedBox(height: 4),
                _TrendLegendRow(
                  label: line.type.label,
                  amount: formatAmount(totalOf(line.totals)),
                  color: line.type.amountColor(semantic),
                  dashes: type == null ? _dashes(line.type) : null,
                ),
              ],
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
                        // The built-in grid skips the line at the top.
                        extraLinesData: ExtraLinesData(
                          extraLinesOnTop: false,
                          horizontalLines: [
                            for (var step = 1; step <= 3; step++)
                              HorizontalLine(
                                y: step / 3,
                                color: theme.colorScheme.outlineVariant,
                                strokeWidth: 1,
                              ),
                          ],
                        ),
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
                            // Above the chart it would cover the legend, so it
                            // stays inside, beside the point.
                            fitInsideVertically: true,
                            tooltipHorizontalAlignment:
                                FLHorizontalAlignment.right,
                            tooltipHorizontalOffset: 12,
                            maxContentWidth: 200,
                            tooltipBorder: BorderSide(
                              color: theme.colorScheme.outlineVariant,
                            ),
                            // The chart sorts the spots by height, so the first
                            // item lists every type in the legend's order.
                            getTooltipItems: (spots) {
                              final index = spots.first.x.toInt() - 1;
                              return [
                                LineTooltipItem(
                                  [
                                    periodFormat.format(
                                      analytics.periodStart(index),
                                    ),
                                    for (final line in series)
                                      '${label(line.type)}'
                                          '${formatAmount(line.totals[index])} '
                                          '(+${formatAmount(line.amounts[index])})',
                                  ].join('\n'),
                                  TextStyle(color: theme.colorScheme.onSurface),
                                ),
                                for (final _ in spots.skip(1)) null,
                              ];
                            },
                            getTooltipColor: (_) => theme.colorScheme.surface,
                          ),
                        ),
                        lineBarsData: [
                          for (final line in series)
                            LineChartBarData(
                              spots: [
                                for (var index = 0; index < shown; index++)
                                  FlSpot(index + 1.0, line.totals[index] / max),
                              ],
                              color: line.type.amountColor(semantic),
                              barWidth: 2,
                              dashArray: type == null
                                  ? _dashes(line.type)
                                  : null,
                              // A line of one point would be invisible.
                              dotData: FlDotData(show: shown == 1),
                              belowBarData: BarAreaData(
                                show: fill != null,
                                color: fill,
                              ),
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

/// A sample of a trend line, its type, and its total at the end.
class _TrendLegendRow extends StatelessWidget {
  const _TrendLegendRow({
    required this.label,
    required this.amount,
    required this.color,
    required this.dashes,
  });

  static const _sampleWidth = 24;

  final String label;
  final String amount;
  final Color color;
  final List<int>? dashes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurface,
    );
    final [dash, gap] = dashes ?? const [_sampleWidth, 0];
    return MergeSemantics(
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var x = 0; x < _sampleWidth; x += dash + gap)
                  Container(
                    width: dash.toDouble(),
                    height: 2,
                    margin: EdgeInsets.only(right: gap.toDouble()),
                    color: color,
                  ),
                const SizedBox(width: 8),
                Flexible(child: Text(label, style: style)),
              ],
            ),
            Text(amount, style: style),
          ],
        ),
      ),
    );
  }
}
