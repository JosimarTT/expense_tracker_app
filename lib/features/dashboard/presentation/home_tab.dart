import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/card_header.dart';
import '../../budgets/domain/budget_calculator.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/profile_money.dart';
import '../../schedules/presentation/due_entries_card.dart';
import '../../transactions/domain/financial_transaction.dart';
import '../domain/spending_analytics.dart';
import 'dashboard_empty_state.dart';
import 'dashboard_summary_card.dart';
import 'home_transaction_date.dart';
import 'savings_goals_card.dart';
import 'spending_charts.dart';
import 'transaction_card.dart';
import '../../profiles/domain/category.dart';

/// The Home tab below the header.
class HomeTab extends StatelessWidget {
  const HomeTab({
    required this.profile,
    required this.categories,
    required this.month,
    required this.transactions,
    required this.summary,
    required this.savingsLeft,
    required this.analytics,
    required this.formatTotal,
    required this.onAdd,
    required this.onShowStats,
    required this.onShowTransactions,
    super.key,
  });

  final LocalProfile profile;
  final List<TransactionCategory> categories;
  final DateTime month;

  /// The transactions of [month], newest first.
  final List<FinancialTransaction> transactions;

  /// Null when the month's totals exceed the supported range.
  final BudgetSummary? summary;

  /// All savings not yet spent; null until loaded.
  final BigInt? savingsLeft;
  final SpendingAnalytics analytics;
  final String Function(BigInt) formatTotal;
  final VoidCallback? onAdd;
  final VoidCallback onShowStats;
  final VoidCallback onShowTransactions;

  @override
  Widget build(BuildContext context) {
    final summary = this.summary;
    final recent = transactions.take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (summary != null)
          DashboardSummaryCard(
            summary: summary,
            formatAmount: (minor) =>
                formatProfileMoney(context, profile, minor),
            savingsLeft: switch (savingsLeft) {
              final left? => formatTotal(left),
              null => null,
            },
          ),
        const SizedBox(height: 16),
        DueEntriesCard(profile: profile),
        SpendingOverview(
          compact: true,
          onShowAll: onShowStats,
          analytics: analytics,
          categories: categories,
          formatAmount: formatTotal,
        ),
        const SizedBox(height: 16),
        SavingsGoalsCard(profile: profile),
        Card(
          key: const Key('recent-transactions'),
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CardHeader(
                  title: 'Recent transactions',
                  action: transactions.isEmpty
                      ? null
                      : TextButton(
                          onPressed: onShowTransactions,
                          child: const Text('View all'),
                        ),
                ),
                const SizedBox(height: 4),
                if (transactions.isEmpty)
                  DashboardEmptyState(month: month, onAdd: onAdd),
                for (var index = 0; index < recent.length; index++) ...[
                  if (index > 0) const SizedBox(height: 8),
                  TransactionCard(
                    profile: profile,
                    categories: categories,
                    transaction: recent[index],
                    dateText: homeTransactionDate(
                      occurredAt: recent[index].occurredAt,
                      selectedMonth: month,
                      now: DateTime.now(),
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
