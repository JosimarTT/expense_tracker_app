import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/l10n.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/profile_selector.dart';
import '../../transactions/presentation/transaction_scope_provider.dart';
import 'active_filter_chips.dart';
import 'dashboard_bottom_bar.dart';
import 'transaction_filter_sheet.dart';

/// The top of every tab: its title, search and filters on the detailed tabs,
/// and the profile and date pickers.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    required this.tab,
    required this.scope,
    required this.profile,
    required this.profiles,
    required this.onProfileSelected,
    required this.homeMonth,
    required this.onShiftDates,
    required this.onResetDates,
    required this.searching,
    required this.search,
    required this.onSearchOpened,
    required this.onSearchClosed,
    required this.onQueryChanged,
    required this.onShowFilters,
    super.key,
  });

  final DashboardTab tab;
  final TransactionScope scope;
  final LocalProfile profile;
  final List<LocalProfile> profiles;
  final ValueChanged<String> onProfileSelected;
  final DateTime homeMonth;

  /// Moves the shown month or year by the given number of months or years.
  final ValueChanged<int> onShiftDates;

  /// Returns from a year or a custom range to the current month.
  final VoidCallback onResetDates;
  final bool searching;
  final TextEditingController search;
  final VoidCallback onSearchOpened;
  final VoidCallback onSearchClosed;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onShowFilters;

  /// Transactions and Stats follow the shared scope instead of Home's month.
  bool get _detailed =>
      tab == DashboardTab.transactions || tab == DashboardTab.stats;

  Widget _datePicker(BuildContext context, ThemeData theme) {
    final dates = scope.dates;
    // Matches the profile selector beside it.
    final inputBorder = theme.inputDecorationTheme.enabledBorder;
    final backToMonths = IconButton(
      tooltip: context.l10n.backToMonths,
      icon: const Icon(Icons.close),
      onPressed: onResetDates,
    );
    if (_detailed && dates.mode == DateRangeMode.custom) {
      return Material(
        color: theme.colorScheme.surface,
        shape: inputBorder,
        child: Row(
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Icon(Icons.date_range),
            ),
            Expanded(
              child: Text(
                dateScopeLabel(dates),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge,
              ),
            ),
            backToMonths,
          ],
        ),
      );
    }
    final isYear = _detailed && dates.mode == DateRangeMode.year;
    return Material(
      color: theme.colorScheme.surface,
      shape: inputBorder,
      child: Row(
        mainAxisSize: _detailed ? MainAxisSize.max : MainAxisSize.min,
        children: [
          IconButton(
            tooltip: isYear
                ? context.l10n.previousYear
                : context.l10n.previousMonth,
            icon: const Icon(Icons.chevron_left),
            onPressed: () => onShiftDates(-1),
          ),
          Flexible(
            fit: _detailed ? FlexFit.tight : FlexFit.loose,
            child: Text(
              _detailed
                  ? dateScopeLabel(dates)
                  : DateFormat.yMMM().format(homeMonth),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge,
            ),
          ),
          IconButton(
            tooltip: isYear ? context.l10n.nextYear : context.l10n.nextMonth,
            icon: const Icon(Icons.chevron_right),
            onPressed: () => onShiftDates(1),
          ),
          if (isYear) backToMonths,
        ],
      ),
    );
  }

  Widget _searchField(BuildContext context) => TextField(
    controller: search,
    autofocus: true,
    onChanged: onQueryChanged,
    decoration: InputDecoration(
      hintText: context.l10n.searchHint,
      prefixIcon: IconButton(
        tooltip: context.l10n.closeSearch,
        icon: const Icon(Icons.arrow_back),
        onPressed: onSearchClosed,
      ),
      suffixIcon: search.text.isEmpty
          ? null
          : IconButton(
              tooltip: context.l10n.clearSearch,
              icon: const Icon(Icons.clear),
              onPressed: () {
                search.clear();
                onQueryChanged('');
              },
            ),
    ),
  );

  Widget _titleRow(BuildContext context, ThemeData theme) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tab.label(context.l10n),
              style: theme.textTheme.headlineMedium,
            ),
          ],
        ),
      ),
      if (_detailed) ...[
        IconButton(
          tooltip: tab == DashboardTab.stats
              ? context.l10n.searchStats
              : context.l10n.searchTransactions,
          icon: const Icon(Icons.search),
          onPressed: onSearchOpened,
        ),
        Badge.count(
          count: scope.activeFilterCount,
          isLabelVisible: scope.activeFilterCount > 0,
          alignment: const AlignmentDirectional(28, 8),
          child: IconButton(
            tooltip: tab == DashboardTab.stats
                ? context.l10n.filterStats
                : context.l10n.filterTransactions,
            icon: const Icon(Icons.tune),
            onPressed: onShowFilters,
          ),
        ),
      ],
    ],
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_detailed && searching) ...[
            _searchField(context),
            const SizedBox(height: 12),
          ] else if (tab != DashboardTab.home) ...[
            _titleRow(context, theme),
            const SizedBox(height: 12),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              if (_detailed) return _datePicker(context, theme);
              final profilePicker = ProfileSelector(
                compact: true,
                nameOnly: tab == DashboardTab.home,
                profiles: profiles,
                selected: profile,
                onSelected: onProfileSelected,
              );
              if (tab == DashboardTab.settings) return profilePicker;
              if (constraints.maxWidth < 320 ||
                  MediaQuery.textScalerOf(context).scale(16) > 22) {
                return Column(
                  children: [
                    profilePicker,
                    const SizedBox(height: 8),
                    _datePicker(context, theme),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: profilePicker),
                  const SizedBox(width: 8),
                  _datePicker(context, theme),
                ],
              );
            },
          ),
          if (_detailed)
            ActiveFilterChips(
              profileId: profile.id,
              showType: tab == DashboardTab.stats,
              onSearchRemoved: onSearchClosed,
            ),
        ],
      ),
    );
  }
}
