import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../domain/financial_transaction.dart';
import '../domain/transaction_filter.dart';

enum DateRangeMode { month, year, custom }

/// The date range of the shared scope. Custom ends are inclusive local days.
class DateScope {
  /// [month], or the current month, which then follows the date.
  DateScope.month(DateTime month)
    : mode = DateRangeMode.month,
      chosenMonth = DateUtils.isSameMonth(month, clock.now())
          ? null
          : DateTime(month.year, month.month),
      chosenYear = null,
      customStart = null,
      customEnd = null;

  /// [year], or the current year, which then follows the date.
  DateScope.year(int year)
    : mode = DateRangeMode.year,
      chosenMonth = null,
      chosenYear = year == clock.now().year ? null : year,
      customStart = null,
      customEnd = null;

  DateScope.custom(DateTime start, DateTime end)
    : mode = DateRangeMode.custom,
      chosenMonth = null,
      chosenYear = null,
      customStart = DateUtils.dateOnly(start.isAfter(end) ? end : start),
      customEnd = DateUtils.dateOnly(start.isAfter(end) ? start : end);

  final DateRangeMode mode;

  /// The month to stay on, or null to show the current one.
  final DateTime? chosenMonth;

  /// The year to stay on, or null to show the current one.
  final int? chosenYear;
  final DateTime? customStart;
  final DateTime? customEnd;

  /// The month shown, or null outside month mode.
  DateTime? get month {
    if (mode != DateRangeMode.month) return null;
    final now = clock.now();
    return chosenMonth ?? DateTime(now.year, now.month);
  }

  /// The year in view: the one shown, or the one the month or range ends in.
  int get year => switch (mode) {
    DateRangeMode.month => month!.year,
    DateRangeMode.year => chosenYear ?? clock.now().year,
    DateRangeMode.custom => customEnd!.year,
  };

  /// Inclusive local start.
  DateTime get start => switch (mode) {
    DateRangeMode.month => month!,
    DateRangeMode.year => DateTime(year),
    DateRangeMode.custom => customStart!,
  };

  /// Exclusive local end.
  DateTime get end => switch (mode) {
    DateRangeMode.month => DateTime(month!.year, month!.month + 1),
    DateRangeMode.year => DateTime(year + 1),
    DateRangeMode.custom => DateTime(
      customEnd!.year,
      customEnd!.month,
      customEnd!.day + 1,
    ),
  };

  @override
  bool operator ==(Object other) =>
      other is DateScope &&
      other.mode == mode &&
      other.chosenMonth == chosenMonth &&
      other.chosenYear == chosenYear &&
      other.customStart == customStart &&
      other.customEnd == customEnd;

  @override
  int get hashCode =>
      Object.hash(mode, chosenMonth, chosenYear, customStart, customEnd);
}

/// The filter and sort choices shared by the Transactions and Stats views of
/// one profile. Home keeps its own month picker and does not read this.
class TransactionScope {
  TransactionScope({
    required this.filter,
    this.sort = TransactionSort.newestFirst,
    this.showArchived = false,
    DateScope? dates,
  }) : dates = dates ?? DateScope.month(clock.now());

  final TransactionFilter filter;
  final TransactionSort sort;
  final DateScope dates;
  final bool showArchived;

  /// [filter] with the date range applied.
  TransactionFilter get rangedFilter =>
      filter.withRange(dates.start, dates.end);

  /// Choices made in the filter sheet. Search is cleared from its own field.
  int get activeFilterCount =>
      (filter.type == null ? 0 : 1) +
      filter.categoryIds.length +
      (sort == TransactionSort.newestFirst ? 0 : 1) +
      (dates.mode == DateRangeMode.month ? 0 : 1);

  TransactionScope copyWith({
    TransactionFilter? filter,
    TransactionSort? sort,
    DateScope? dates,
    bool? showArchived,
  }) => TransactionScope(
    filter: filter ?? this.filter,
    sort: sort ?? this.sort,
    dates: dates ?? this.dates,
    showArchived: showArchived ?? this.showArchived,
  );
}

class TransactionScopeNotifier extends Notifier<TransactionScope> {
  TransactionScopeNotifier(this.profileId);

  final String profileId;

  @override
  TransactionScope build() => TransactionScope(filter: TransactionFilter());

  void setDates(DateScope dates) => state = state.copyWith(dates: dates);

  void setType(TransactionType? type) {
    var filter = state.filter.withType(type);
    if (filter.categoryIds.isNotEmpty) {
      final categories = ref.read(categoriesProvider(profileId)).requireValue;
      filter = filter.withCategories(
        categories
            .where(
              (category) =>
                  (type == null || category.type == type) &&
                  filter.categoryIds.contains(category.id),
            )
            .map((category) => category.id),
      );
    }
    state = state.copyWith(filter: filter);
  }

  void setShowArchived(bool showArchived) {
    var filter = state.filter;
    if (!showArchived && filter.categoryIds.isNotEmpty) {
      final categories = ref.read(categoriesProvider(profileId)).requireValue;
      filter = filter.withCategories(
        categories
            .where(
              (category) =>
                  !category.isArchived &&
                  filter.categoryIds.contains(category.id),
            )
            .map((category) => category.id),
      );
    }
    state = state.copyWith(filter: filter, showArchived: showArchived);
  }

  void setCategories(Iterable<String> ids) =>
      state = state.copyWith(filter: state.filter.withCategories(ids));

  void setQuery(String query) =>
      state = state.copyWith(filter: state.filter.withQuery(query));

  /// Clears type, categories and search, keeping dates and sort.
  void clearFilters() => state = state.copyWith(filter: TransactionFilter());

  void setSort(TransactionSort sort) => state = state.copyWith(sort: sort);

  /// Clears type, categories, sort and dates (back to the current month),
  /// keeping the search text.
  void reset() => state = TransactionScope(
    filter: TransactionFilter(query: state.filter.query),
  );
}

final transactionScopeProvider =
    NotifierProvider.family<TransactionScopeNotifier, TransactionScope, String>(
      TransactionScopeNotifier.new,
    );

typedef FilteredTransactionsKey = ({
  String profileId,
  TransactionFilter filter,
  TransactionSort sort,
  int limit,
});

final filteredTransactionsProvider = StreamProvider.autoDispose
    .family<TransactionPage, FilteredTransactionsKey>(
      (ref, key) => ref
          .watch(transactionRepositoryProvider)
          .watchPage(
            key.profileId,
            key.filter,
            sort: key.sort,
            limit: key.limit,
          ),
    );

typedef FilteredCountKey = ({String profileId, TransactionFilter filter});

final filteredCountProvider = StreamProvider.autoDispose
    .family<int, FilteredCountKey>(
      (ref, key) => ref
          .watch(transactionRepositoryProvider)
          .watchTotals(key.profileId, key.filter)
          .map((totals) => totals.count),
    );
