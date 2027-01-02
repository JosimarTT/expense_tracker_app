import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../app/providers.dart';
import '../../../app/today_provider.dart';
import '../../../core/errors/user_error.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../../core/widgets/error_snack_bar.dart';
import '../../../core/widgets/message_card.dart';
import '../../backup/presentation/backup_settings.dart';
import '../../budgets/domain/budget_calculator.dart';
import '../../budgets/domain/budget_rule.dart';
import '../../budgets/domain/category_limit.dart';
import '../../budgets/presentation/budget_dialog.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/profile_dialog.dart';
import '../../profiles/presentation/profile_money.dart';
import '../../profiles/presentation/welcome_view.dart';
import '../../schedules/presentation/due_reminders_listener.dart';
import '../../schedules/presentation/schedule_processor.dart';
import '../../transactions/domain/financial_transaction.dart';
import '../../transactions/domain/transaction_filter.dart';
import '../../transactions/presentation/transaction_providers.dart';
import '../../transactions/presentation/transaction_scope_provider.dart';
import '../../transactions/domain/new_transaction_date.dart';
import '../../transactions/presentation/transaction_dialog.dart';
import '../domain/spending_analytics.dart';
import 'dashboard_bottom_bar.dart';
import 'dashboard_empty_state.dart';
import 'dashboard_header.dart';
import 'home_tab.dart';
import 'category_limits_card.dart';
import 'monthly_budget_card.dart';
import 'savings_goals_card.dart';
import 'settings_tab.dart';
import 'stats_analytics_panel.dart';
import 'transaction_filter_sheet.dart';
import 'transactions_tab.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  String? _selectedProfileId;
  bool _creatingProfile = false;
  bool _restoring = false;

  /// Remounts the dashboard after a restore.
  int _restores = 0;

  /// Remounts the profile's dashboard on Home after a tapped reminder.
  int _reminderTaps = 0;

  void _openReminder(String profileId) {
    final profiles = ref.read(profilesProvider).value ?? const [];
    if (!profiles.any((profile) => profile.id == profileId)) return;
    setState(() => _reminderTaps++);
    unawaited(_selectProfile(profileId));
  }

  Future<void> _createProfile() async {
    if (_creatingProfile) return;
    setState(() => _creatingProfile = true);
    try {
      final id = await showProfileDialog(context);
      if (id != null && mounted) unawaited(_selectProfile(id));
    } finally {
      if (mounted) setState(() => _creatingProfile = false);
    }
  }

  Future<void> _restoreBackup({required bool everything}) async {
    if (_restoring) return;
    // A leftover Undo must not add an old entry to the restored data.
    ScaffoldMessenger.of(context).clearSnackBars();
    setState(() => _restoring = true);
    try {
      final restored = await restoreBackup(
        context,
        ref,
        everything: everything,
      );
      if (restored && mounted) {
        // Filters may name categories that the restore removed.
        ref.invalidate(transactionScopeProvider);
        setState(() {
          // The backup brings its own selected profile.
          if (everything) _selectedProfileId = null;
          // A new processor also posts the restored schedules that are due.
          _restores++;
        });
      }
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  /// Switches at once, then saves the choice for the next launch.
  Future<void> _selectProfile(String id) async {
    setState(() => _selectedProfileId = id);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(settingsRepositoryProvider).setActiveProfileId(id);
    } on Object catch (error) {
      if (mounted) {
        showErrorSnackBar(
          messenger,
          (l10n, reason) => l10n.rememberProfileFailed(reason),
          error,
        );
      }
    }
  }

  // Above every state, so that deleting the last profile clears reminders too.
  @override
  Widget build(BuildContext context) =>
      DueRemindersListener(onOpenProfile: _openReminder, child: _content());

  Widget _content() {
    final profiles = ref.watch(profilesProvider);
    final savedId = ref.watch(activeProfileIdProvider);
    // Each state has its own Scaffold: messages show in the outermost one, and
    // only the dashboard's places them above its bottom bar.
    return profiles.when(
      loading: () => const _Loading(),
      error: (error, stack) => Scaffold(
        body: _LoadError(
          message: context.l10n.profilesLoadFailed,
          onRetry: () => ref.invalidate(profilesProvider),
        ),
      ),
      data: (items) {
        if (items.isEmpty) {
          return Scaffold(
            body: WelcomeView(
              onCreateProfile: _restoring ? null : _createProfile,
              onRestoreBackup: _creatingProfile || _restoring
                  ? null
                  : () => _restoreBackup(everything: true),
              restoring: _restoring,
            ),
          );
        }
        // Wait for the saved choice, so another profile never shows first.
        if (_selectedProfileId == null && savedId.isLoading) {
          return const _Loading();
        }
        final wantedId = _selectedProfileId ?? savedId.value;
        final selected =
            items.where((profile) => profile.id == wantedId).firstOrNull ??
            items.first;
        return ScheduleProcessor(
          key: ValueKey(_restores),
          profiles: items,
          child: _ProfileDashboard(
            key: ValueKey((selected.id, _reminderTaps)),
            profile: selected,
            profiles: items,
            onSelected: _selectProfile,
            onCreateProfile: _creatingProfile ? null : _createProfile,
            onRestoreBackup: _restoring
                ? null
                : () async {
                    // Added profiles must not take the shown one's place.
                    await _selectProfile(selected.id);
                    if (mounted) await _restoreBackup(everything: false);
                  },
          ),
        );
      },
    );
  }
}

class _ProfileDashboard extends ConsumerStatefulWidget {
  const _ProfileDashboard({
    required this.profile,
    required this.profiles,
    required this.onSelected,
    required this.onCreateProfile,
    required this.onRestoreBackup,
    super.key,
  });
  final LocalProfile profile;
  final List<LocalProfile> profiles;
  final ValueChanged<String> onSelected;
  final VoidCallback? onCreateProfile;
  final Future<void> Function()? onRestoreBackup;

  @override
  ConsumerState<_ProfileDashboard> createState() => _ProfileDashboardState();
}

class _ProfileDashboardState extends ConsumerState<_ProfileDashboard> {
  /// Home's month, also used by Stats outside the month view.
  DateScope _home = DateScope.month(clock.now());
  DateTime get _homeMonth => _home.month!;

  /// Deleted rows, hidden before the list reloads without them.
  final _hiddenIds = <String>{};
  DashboardTab _tab = DashboardTab.home;
  bool _searching = false;
  // Shown while the next month's window loads, so month navigation never
  // flashes a spinner.
  List<FinancialTransaction>? _lastTransactions;
  TransactionPage? _lastFiltered;
  static const _pageSize = 100;
  int _limit = _pageSize;
  TransactionFilter? _pagedFilter;
  TransactionSort? _pagedSort;
  bool _swipeHintDismissed = false;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    final query = ref
        .read(transactionScopeProvider(widget.profile.id))
        .filter
        .query;
    _search.text = query;
    _searching = query.isNotEmpty;
  }

  TransactionScopeNotifier get _scopeNotifier =>
      ref.read(transactionScopeProvider(widget.profile.id).notifier);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _formatAmount(int minor) =>
      formatProfileMoney(context, widget.profile, minor);

  String _formatTotal(BigInt amount) =>
      formatProfileTotal(context, widget.profile, amount);

  void _showMonth(DateTime month) =>
      _scopeNotifier.setDates(DateScope.month(month));

  /// Opens [tab] on Home's month.
  void _openFromHome(DashboardTab tab) {
    _showMonth(_homeMonth);
    setState(() => _tab = tab);
  }

  /// Deletes at once; the message's Undo saves the entry again.
  Future<void> _deleteTransaction(FinancialTransaction transaction) async {
    // Read now: Undo may be tapped after this dashboard is gone.
    final repository = ref.read(transactionRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    // A screen reader needs longer than the message would stay.
    final persist = MediaQuery.accessibleNavigationOf(context);
    setState(() => _hiddenIds.add(transaction.id));
    void show() {
      if (mounted) setState(() => _hiddenIds.remove(transaction.id));
    }

    Future<void> undo() async {
      try {
        await repository.save(transaction);
        show();
      } on Object catch (error) {
        showErrorSnackBar(
          messenger,
          (l10n, reason) => l10n.restoreTransactionFailed(reason),
          error,
        );
      }
    }

    try {
      await repository.delete(
        profileId: transaction.profileId,
        transactionId: transaction.id,
      );
    } on Object catch (error) {
      show();
      showErrorSnackBar(
        messenger,
        (l10n, reason) => l10n.deleteTransactionFailed(reason),
        error,
      );
      return;
    }
    // Only the latest deletion can be undone.
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.transactionDeleted),
          duration: const Duration(seconds: 6),
          persist: persist,
          action: SnackBarAction(label: l10n.undo, onPressed: undo),
        ),
      );
  }

  Future<void> _deleteBudget(BudgetRule budget) async {
    final confirmed = await confirmDelete(
      context,
      title: context.l10n.deleteBudgetTitle,
      message: context.l10n.deleteBudgetMessage(
        DateFormat.yMMMM().format(budget.month),
      ),
    );
    if (!confirmed || !mounted) return;
    try {
      await ref
          .read(budgetRepositoryProvider)
          .delete(profileId: budget.profileId, budgetId: budget.id);
    } on Object catch (error) {
      if (mounted) {
        showErrorSnackBar(
          ScaffoldMessenger.of(context),
          (l10n, reason) => l10n.deleteBudgetFailed(reason),
          error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.profile.id;
    // Rebuilds on a new day, when the current month may have changed.
    ref.watch(todayProvider);
    final scope = ref.watch(transactionScopeProvider(id));
    final budgetMonth =
        _tab == DashboardTab.stats && scope.dates.mode == DateRangeMode.month
        ? scope.dates.month!
        : _homeMonth;
    final categories = ref.watch(categoriesProvider(id));
    final window = (profileId: id, month: budgetMonth);
    final transactions = ref.watch(monthWindowTransactionsProvider(window));
    final budgets = ref.watch(budgetsProvider(id));
    // Only preselects a category, so it neither blocks nor fails the page.
    final recentCategoryIds =
        ref.watch(recentCategoryIdsProvider(id)).value ?? const {};
    if (categories.hasError || transactions.hasError || budgets.hasError) {
      return Scaffold(
        body: _LoadError(
          message: context.l10n.profileLoadFailed,
          onRetry: () {
            ref.invalidate(categoriesProvider(id));
            ref.invalidate(monthWindowTransactionsProvider(window));
            ref.invalidate(budgetsProvider(id));
          },
        ),
      );
    }
    if (transactions.hasValue) _lastTransactions = transactions.requireValue;
    final loaded = _lastTransactions;
    if (!categories.hasValue || loaded == null || !budgets.hasValue) {
      return const _Loading();
    }
    final start = budgetMonth.toUtc();
    final end = DateTime(budgetMonth.year, budgetMonth.month + 1).toUtc();
    // Keeps the repository's newest-first order.
    final monthTransactions = loaded
        .where(
          (row) =>
              !row.occurredAt.isBefore(start) && row.occurredAt.isBefore(end),
        )
        .toList();
    final rule = budgets.requireValue
        .where(
          (budget) =>
              budget.month.year == budgetMonth.year &&
              budget.month.month == budgetMonth.month,
        )
        .firstOrNull;
    // Budgets are ordered by month, so the last earlier one is the most recent.
    final template = budgets.requireValue
        .where(
          (budget) =>
              budget.month.isBefore(budgetMonth) && budget.hasStandardBuckets,
        )
        .lastOrNull;
    // A budget stays in use until a later month has its own.
    final activeBudget = rule ?? template;
    BudgetSummary? summary;
    try {
      summary = const BudgetCalculator().calculate(
        rule:
            activeBudget?.inMonth(budgetMonth) ??
            BudgetRule(
              id: 'summary-only',
              profileId: id,
              name: 'Monthly summary',
              month: budgetMonth,
              buckets: [
                BudgetBucket(
                  id: 'summary',
                  name: 'Summary',
                  allocationBps: 10000,
                ),
              ],
            ),
        categoryBuckets: {
          for (final category in categories.requireValue)
            category.id: ?category.defaultBudgetBucket,
        },
        transactions: monthTransactions,
      );
    } on UserError {
      // Keep entries editable even when an aggregate cannot be represented.
      summary = null;
    }
    final categoryLimits = categoryLimitProgress(
      profileId: id,
      month: budgetMonth,
      categories: categories.requireValue,
      transactions: monthTransactions,
    );
    final savingsLeft = ref.watch(savingsLeftProvider(id)).value;
    final canEditBudget = rule == null || rule.hasStandardBuckets;
    final canAdd = categories.requireValue.any(
      (category) => !category.isArchived && !category.isSystem,
    );
    void addTransaction() {
      final date = newTransactionDate(switch (_tab) {
        DashboardTab.home => _homeMonth,
        DashboardTab.transactions || DashboardTab.stats => scope.dates.month,
        DashboardTab.settings => null,
      }, clock.now());
      showAdaptiveForm<void>(
        context: context,
        builder: (_) => TransactionDialog(
          profile: widget.profile,
          categories: categories.requireValue,
          initialDate: date,
          recentCategoryIds: recentCategoryIds,
        ),
      );
    }

    void editBudget() => showAdaptiveForm<void>(
      context: context,
      builder: (_) => BudgetDialog(
        profileId: id,
        month: budgetMonth,
        existing: rule,
        template: template,
      ),
    );
    final analytics = SpendingAnalytics(
      profileId: id,
      month: _homeMonth,
      transactions: loaded,
    );
    final isMonthScope = scope.dates.mode == DateRangeMode.month;
    final totalsExceeded = MessageCard(context.l10n.totalsExceeded);

    List<Widget> transactionItems() {
      final rangedFilter = scope.rangedFilter;
      if (_pagedFilter != rangedFilter || _pagedSort != scope.sort) {
        _pagedFilter = rangedFilter;
        _pagedSort = scope.sort;
        _limit = _pageSize;
      }
      final result = ref.watch(
        filteredTransactionsProvider((
          profileId: id,
          filter: rangedFilter,
          sort: scope.sort,
          limit: _limit,
        )),
      );
      if (result.hasValue) _lastFiltered = result.requireValue;
      // A failed query shows no earlier rows as if they were its result.
      final filtered = result.hasError ? null : _lastFiltered;
      final visible = [
        for (final row in filtered?.items ?? const <FinancialTransaction>[])
          if (!_hiddenIds.contains(row.id)) row,
      ];
      Widget? emptyState;
      if (result.hasError) {
        emptyState = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MessageCard(context.l10n.transactionsLoadFailed),
            TextButton(
              onPressed: () => ref.invalidate(filteredTransactionsProvider),
              child: Text(context.l10n.retry),
            ),
          ],
        );
        // Not [visible], so hiding the last row does not flash the empty state.
      } else if (filtered != null && filtered.items.isEmpty) {
        final monthIsEmpty =
            isMonthScope &&
            ref
                    .watch(
                      filteredCountProvider((
                        profileId: id,
                        filter: TransactionFilter().withRange(
                          scope.dates.start,
                          scope.dates.end,
                        ),
                      )),
                    )
                    .value ==
                0;
        emptyState = monthIsEmpty
            ? DashboardEmptyState(
                month: scope.dates.month!,
                onAdd: canAdd ? addTransaction : null,
              )
            : MessageCard(
                context.l10n.noFilterMatches,
                icon: Icons.search_off_rounded,
              );
      }
      return transactionsTabItems(
        context,
        profile: widget.profile,
        categories: categories.requireValue,
        transactions: visible,
        selectedType: scope.filter.type,
        onTypeSelected: _scopeNotifier.setType,
        showSwipeHint: !_swipeHintDismissed,
        onDismissSwipeHint: () => setState(() => _swipeHintDismissed = true),
        onDelete: _deleteTransaction,
        emptyState: emptyState,
        onLoadMore: filtered?.hasMore ?? false
            ? () => setState(() => _limit += _pageSize)
            : null,
      );
    }

    // Budget, limits and goals ignore the type, category and search filters.
    final noteUnfiltered =
        !scope.filter.matchesAllEntries &&
        (isMonthScope || SavingsGoalsCard.hasGoals(categories.requireValue));

    final content = switch (_tab) {
      DashboardTab.home => [
        if (summary == null) totalsExceeded,
        HomeTab(
          profile: widget.profile,
          categories: categories.requireValue,
          month: _homeMonth,
          transactions: monthTransactions,
          summary: summary,
          savingsLeft: savingsLeft,
          analytics: analytics,
          formatTotal: _formatTotal,
          onAdd: canAdd ? addTransaction : null,
          onShowStats: () => _openFromHome(DashboardTab.stats),
          onShowTransactions: () => _openFromHome(DashboardTab.transactions),
        ),
      ],
      DashboardTab.transactions => transactionItems(),
      DashboardTab.stats => [
        if (isMonthScope && summary == null) ...[
          totalsExceeded,
          const SizedBox(height: 16),
        ],
        StatsAnalyticsPanel(
          key: ValueKey(id),
          profile: widget.profile,
          categories: categories.requireValue,
          formatAmount: _formatTotal,
        ),
        if (noteUnfiltered)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 24, 4, 0),
            child: Text(
              context.l10n.notFiltered,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        if (isMonthScope) ...[
          // The first section's header brings the gap under the note.
          if (!noteUnfiltered) const SizedBox(height: 12),
          MonthlyBudgetCard(
            rule: activeBudget,
            summary: summary,
            formatAmount: _formatAmount,
            onEdit: canEditBudget ? editBudget : null,
            onDelete: activeBudget == null
                ? null
                : () => _deleteBudget(activeBudget),
          ),
        ],
        if (isMonthScope && categoryLimits.isNotEmpty) ...[
          const SizedBox(height: 12),
          CategoryLimitsCard(
            limits: categoryLimits,
            formatAmount: _formatTotal,
          ),
        ],
        SavingsGoalsCard(
          profile: widget.profile,
          topGap: noteUnfiltered && !isMonthScope ? 0 : 12,
        ),
      ],
      DashboardTab.settings => [
        SettingsTab(
          profile: widget.profile,
          onCreateProfile: widget.onCreateProfile,
          onRestoreBackup: widget.onRestoreBackup,
        ),
      ],
    };

    final header = DashboardHeader(
      tab: _tab,
      scope: scope,
      profile: widget.profile,
      profiles: widget.profiles,
      onProfileSelected: widget.onSelected,
      homeMonth: _homeMonth,
      onShiftDates: (delta) {
        if (_tab == DashboardTab.home) {
          setState(() {
            _home = DateScope.month(
              DateTime(_homeMonth.year, _homeMonth.month + delta),
            );
          });
        } else if (scope.dates.mode == DateRangeMode.year) {
          _scopeNotifier.setDates(DateScope.year(scope.dates.year + delta));
        } else {
          final month = scope.dates.month!;
          _showMonth(DateTime(month.year, month.month + delta));
        }
      },
      onResetDates: () => _showMonth(clock.now()),
      searching: _searching,
      search: _search,
      onSearchOpened: () => setState(() => _searching = true),
      onSearchClosed: () => setState(() {
        _searching = false;
        _search.clear();
        _scopeNotifier.setQuery('');
      }),
      onQueryChanged: (query) => setState(() => _scopeNotifier.setQuery(query)),
      onShowFilters: () => showTransactionFilterSheet(context, profileId: id),
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              key: ValueKey('dashboard-content-${_tab.index}'),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [header, ...content],
            ),
          ),
        ),
      ),
      bottomNavigationBar: DashboardBottomBar(
        selected: _tab,
        onSelected: (tab) {
          if (tab == DashboardTab.transactions &&
              _tab == DashboardTab.home &&
              isMonthScope) {
            _openFromHome(tab);
          } else {
            setState(() => _tab = tab);
          }
        },
        onAdd: canAdd ? addTransaction : null,
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message, textAlign: TextAlign.center),
        TextButton(onPressed: onRetry, child: Text(context.l10n.retry)),
      ],
    ),
  );
}
