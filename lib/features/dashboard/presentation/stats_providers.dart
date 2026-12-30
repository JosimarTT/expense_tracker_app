import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../transactions/domain/financial_transaction.dart';
import '../../transactions/domain/transaction_filter.dart';

typedef StatsQuery = ({String profileId, TransactionFilter filter});
typedef TrendQuery = ({
  String profileId,
  TransactionFilter filter,
  PeriodGranularity granularity,
});

final statsTotalsProvider = StreamProvider.autoDispose
    .family<TransactionTotals, StatsQuery>(
      (ref, key) => ref
          .watch(transactionRepositoryProvider)
          .watchTotals(key.profileId, key.filter),
    );

final statsCategoriesProvider = StreamProvider.autoDispose
    .family<Map<String, BigInt>, StatsQuery>(
      (ref, key) => ref
          .watch(transactionRepositoryProvider)
          .watchCategoryTotals(
            key.profileId,
            TransactionType.expense,
            key.filter,
          ),
    );

final statsPeriodsProvider = StreamProvider.autoDispose
    .family<List<PeriodTotal>, TrendQuery>(
      (ref, key) => ref
          .watch(transactionRepositoryProvider)
          .watchPeriodTotals(key.profileId, key.filter, key.granularity),
    );

/// The type a profile's Stats trend shows; null shows all types. Not
/// autoDispose: it lasts until the app closes.
class TrendTypeNotifier extends Notifier<TransactionType?> {
  @override
  TransactionType? build() => TransactionType.expense;

  void select(TransactionType? type) => state = type;
}

final trendTypeProvider =
    NotifierProvider.family<TrendTypeNotifier, TransactionType?, String>(
      (_) => TrendTypeNotifier(),
    );
