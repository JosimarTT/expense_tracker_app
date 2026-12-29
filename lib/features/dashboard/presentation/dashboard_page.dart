import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../app/providers.dart';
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
import 'profile_tab.dart';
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
        showErrorSnackBar(messenger, 'remember the selected profile', error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profiles = ref.watch(profilesProvider);
    final savedId = ref.watch(activeProfileIdProvider);
    return Scaffold(
      body: profiles.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _LoadError(
          message:
              'Could not load local profiles. Your data has not been reset.',
          onRetry: () => ref.invalidate(profilesProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return WelcomeView(
              onCreateProfile: _restoring ? null : _createProfile,
              onRestoreBackup: _creatingProfile || _restoring
                  ? null
                  : () => _restoreBackup(everything: true),
              restoring: _restoring,
            );
          }
          // Wait for the saved choice, so another profile never shows first.
          if (_selectedProfileId == null && savedId.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final wantedId = _selectedProfileId ?? savedId.value;
          final selected =
              items.where((profile) => profile.id == wantedId).firstOrNull ??
              items.first;
          return ScheduleProcessor(
            key: ValueKey(_restores),
            profiles: items,
            child: _ProfileDashboard(
              key: ValueKey(selected.id),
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
      ),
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

class _ProfileDashboardState extends ConsumerState<_ProfileDashboard>
    with WidgetsBindingObserver {
  /// Home's month, also used by Stats outside the month view.
  DateScope _home = DateScope.month(clock.now());
  DateTime get _homeMonth => _home.month!;
  final _deletingIds = <String>{};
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
    WidgetsBinding.instance.addObserver(this);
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
    WidgetsBinding.instance.removeObserver(this);
    _search.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The month may have changed since the last build.
    if (state == AppLifecycleState.resumed) setState(() {});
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

  Future<void> _deleteTransaction(FinancialTransaction transaction) async {
    final confirmed = await confirmDelete(
      context,
      title: 'Delete transaction?',
      message: 'The entry will be removed from your totals.',
    );
    if (!confirmed || !mounted) return;
    setState(() => _deletingIds.add(transaction.id));
    try {
      await ref
          .read(transactionRepositoryProvider)
          .delete(profileId: widget.profile.id, transactionId: transaction.id);
    } on Object catch (error) {
      if (mounted) {
        showErrorSnackBar(
          ScaffoldMessenger.of(context),
          'delete transaction',
          error,
        );
      }
    } finally {
      if (mounted) setState(() => _deletingIds.remove(transaction.id));
    }
  }

  Future<void> _deleteBudget(BudgetRule budget) async {
    final confirmed = await confirmDelete(
      context,
      title: 'Delete budget?',
      message:
          'Delete the budget for ${DateFormat.yMMMM().format(budget.month)}? '
          'Your transactions are kept.',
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
          'delete budget',
          error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.profile.id;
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
      return _LoadError(
        message: 'Could not load this profile. Try again.',
        onRetry: () {
          ref.invalidate(categoriesProvider(id));
          ref.invalidate(monthWindowTransactionsProvider(window));
          ref.invalidate(budgetsProvider(id));
        },
      );
    }
    if (transactions.hasValue) _lastTransactions = transactions.requireValue;
    final loaded = _lastTransactions;
    if (!categories.hasValue || loaded == null || !budgets.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    final start = budgetMonth.toUtc();
    final end = DateTime(budgetMonth.year, budgetMonth.month + 1).toUtc();
    final monthTransactions =
        loaded
            .where(
              (row) =>
                  !row.occurredAt.isBefore(start) &&
                  row.occurredAt.isBefore(end),
            )
            .toList()
          ..sort((a, b) {
            final byDate = b.occurredAt.compareTo(a.occurredAt);
            return byDate != 0 ? byDate : a.id.compareTo(b.id);
          });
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
    BudgetSummary? summary;
    try {
      summary = const BudgetCalculator().calculate(
        rule:
            rule ??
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
    } on StateError {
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
        DashboardTab.profile => null,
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
    const totalsExceeded = MessageCard(
      'Monthly totals exceed the supported range. Edit or delete an entry to calculate totals.',
    );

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
      final filtered = _lastFiltered;
      final visible = filtered?.items ?? const <FinancialTransaction>[];
      Widget? emptyState;
      if (filtered != null && visible.isEmpty) {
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
            : const MessageCard(
                'No transactions match your filters.',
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
        deletingIds: _deletingIds,
        onDelete: _deleteTransaction,
        emptyState: emptyState,
        onLoadMore: filtered?.hasMore ?? false
            ? () => setState(() => _limit += _pageSize)
            : null,
      );
    }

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
        if (isMonthScope)
          MonthlyBudgetCard(
            rule: rule,
            summary: summary,
            formatAmount: _formatAmount,
            onEdit: canEditBudget ? editBudget : null,
            onDelete: rule == null ? null : () => _deleteBudget(rule),
          ),
        if (isMonthScope && categoryLimits.isNotEmpty) ...[
          const SizedBox(height: 16),
          CategoryLimitsCard(
            limits: categoryLimits,
            formatAmount: _formatTotal,
          ),
        ],
      ],
      DashboardTab.profile => [
        ProfileTab(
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
      onShiftMonth: (delta) {
        if (_tab == DashboardTab.home) {
          setState(() {
            _home = DateScope.month(
              DateTime(_homeMonth.year, _homeMonth.month + delta),
            );
          });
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
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}
