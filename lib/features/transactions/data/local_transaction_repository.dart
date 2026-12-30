import 'package:drift/drift.dart';

import '../../../core/ids/require_id.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/wall_clock.dart';
import '../../../core/dates/month_key.dart';
import '../domain/financial_transaction.dart';
import '../domain/transaction_repository.dart';
import '../domain/transaction_filter.dart';
import '../../savings/data/local_savings_repository.dart';
import '../../profiles/domain/category.dart';

class LocalTransactionRepository implements TransactionRepository {
  LocalTransactionRepository(this._database, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _database;
  final DateTime Function() _now;

  @override
  Stream<TransactionPage> watchPage(
    String profileId,
    TransactionFilter filter, {
    TransactionSort sort = TransactionSort.newestFirst,
    int? limit,
  }) {
    requireId(profileId);
    if (limit != null && limit < 1) {
      throw ArgumentError.value(limit, 'limit', 'Must be positive.');
    }
    final where = _where(profileId, filter);
    final direction = sort == TransactionSort.newestFirst ? 'DESC' : 'ASC';
    final sql =
        'SELECT t.* FROM transactions t ${where.sql} '
        'ORDER BY t.occurred_at $direction, t.created_at $direction, '
        't.transaction_id $direction'
        '${limit == null ? '' : ' LIMIT ${limit + 1}'}';
    return _database
        .customSelect(sql, variables: where.variables, readsFrom: _tables)
        .watch()
        .map((rows) {
          final more = limit != null && rows.length > limit;
          return TransactionPage(
            items: [
              for (final row in rows.take(limit ?? rows.length))
                FinancialTransaction(
                  id: row.read<String>('transaction_id'),
                  profileId: row.read<String>('profile_id'),
                  notes: row.read<String>('notes'),
                  amountMinor: row.read<int>('amount_minor'),
                  type: TransactionType.values.byName(row.read<String>('type')),
                  categoryId: row.read<String>('category_id'),
                  savingsMonth: row.readNullable<String>('savings_month'),
                  paidFromSavings: row.read<int>('paid_from_savings') == 1,
                  occurredAt: fromWallClockMillis(row.read<int>('occurred_at')),
                ),
            ],
            hasMore: more,
          );
        });
  }

  @override
  Stream<TransactionTotals> watchTotals(
    String profileId,
    TransactionFilter filter,
  ) {
    requireId(profileId);
    final where = _where(profileId, filter);
    return _database
        .customSelect(
          'SELECT t.type AS type, COUNT(*) AS n, '
          'MIN(t.occurred_at) AS first_at, MAX(t.occurred_at) AS last_at, '
          'SUM(t.amount_minor / 1000000) AS hi, '
          'SUM(t.amount_minor % 1000000) AS lo, '
          '$_fromSavingsSums '
          'FROM transactions t ${where.sql} GROUP BY t.type',
          variables: where.variables,
          readsFrom: _tables,
        )
        .watch()
        .map(_totalsFrom);
  }

  @override
  Stream<Map<String, BigInt>> watchCategoryTotals(
    String profileId,
    TransactionType type,
    TransactionFilter filter,
  ) {
    requireId(profileId);
    final where = _where(profileId, filter);
    return _database
        .customSelect(
          'SELECT t.category_id AS category_id, '
          'SUM(t.amount_minor / 1000000) AS hi, '
          'SUM(t.amount_minor % 1000000) AS lo '
          'FROM transactions t ${where.sql} AND t.type = ? '
          'GROUP BY t.category_id',
          variables: [...where.variables, Variable.withString(type.name)],
          readsFrom: _tables,
        )
        .watch()
        .map(
          (rows) => {
            for (final row in rows)
              row.read<String>('category_id'): _exactSum(row),
          },
        );
  }

  @override
  Stream<List<PeriodTotal>> watchPeriodTotals(
    String profileId,
    TransactionFilter filter,
    PeriodGranularity granularity,
  ) {
    requireId(profileId);
    final where = _where(profileId, filter);
    // The probe also carries a change token so edits re-run the bucket query.
    return _database
        .customSelect(
          'SELECT MIN(t.occurred_at) AS lo, MAX(t.occurred_at) AS hi, '
          'COUNT(*) AS n, COALESCE(SUM(t.local_revision), 0) AS rev, '
          'COALESCE(MAX(t.updated_at), 0) AS upd '
          'FROM transactions t ${where.sql}',
          variables: where.variables,
          readsFrom: _tables,
        )
        .watch()
        .asyncMap((probe) async {
          final row = probe.single;
          if (row.read<int>('n') == 0) return const <PeriodTotal>[];
          final first = fromWallClockMillis(row.read<int>('lo'));
          final last = fromWallClockMillis(row.read<int>('hi'));
          var from = granularity.floor(filter.start ?? first);
          final until = filter.end?.toLocal() ?? last.toLocal();
          final bounds = <(DateTime, DateTime)>[];
          while (filter.end == null
              ? !from.isAfter(until)
              : from.isBefore(until)) {
            bounds.add((from, granularity.next(from)));
            from = granularity.next(from);
            if (bounds.length > _maxPeriods) {
              throw ArgumentError(
                'Too many $granularity periods; use a coarser granularity.',
              );
            }
          }
          final values = [
            for (var i = 0; i < bounds.length; i++)
              '($i, ${toWallClockMillis(bounds[i].$1)}, '
                  '${toWallClockMillis(bounds[i].$2)})',
          ];
          final rows = await _database
              .customSelect(
                'WITH b(idx, s, e) AS (VALUES ${values.join(', ')}) '
                'SELECT b.idx AS idx, t.type AS type, COUNT(*) AS n, '
                'MIN(t.occurred_at) AS first_at, MAX(t.occurred_at) AS last_at, '
                'SUM(t.amount_minor / 1000000) AS hi, '
                'SUM(t.amount_minor % 1000000) AS lo, '
                '$_fromSavingsSums '
                'FROM transactions t JOIN b '
                'ON t.occurred_at >= b.s AND t.occurred_at < b.e '
                '${where.sql} GROUP BY b.idx, t.type',
                variables: where.variables,
                readsFrom: _tables,
              )
              .get();
          final byIndex = <int, List<QueryRow>>{};
          for (final r in rows) {
            byIndex.putIfAbsent(r.read<int>('idx'), () => []).add(r);
          }
          return [
            for (var i = 0; i < bounds.length; i++)
              PeriodTotal(
                start: bounds[i].$1,
                end: bounds[i].$2,
                totals: _totalsFrom(byIndex[i] ?? const []),
              ),
          ];
        });
  }

  static const _maxPeriods = 1000;

  static const _fromSavingsSums =
      'SUM(t.paid_from_savings * (t.amount_minor / 1000000)) AS savings_hi, '
      'SUM(t.paid_from_savings * (t.amount_minor % 1000000)) AS savings_lo';

  @override
  Stream<Map<TransactionType, String>> watchRecentCategoryIds(
    String profileId,
  ) {
    requireId(profileId);
    // SQLite takes category_id from the row that holds MAX(created_at).
    return _database
        .customSelect(
          'SELECT t.type AS type, t.category_id AS category_id, '
          'MAX(t.created_at) FROM transactions t '
          'JOIN categories c ON c.profile_id = t.profile_id '
          'AND c.category_id = t.category_id '
          'WHERE t.profile_id = ?1 AND t.deleted_at IS NULL '
          'AND t.savings_month IS NULL AND c.deleted_at IS NULL '
          'AND t.transaction_id NOT IN ('
          'SELECT o.transaction_id FROM schedule_occurrences o '
          'WHERE o.profile_id = ?1 AND o.transaction_id IS NOT NULL) '
          'GROUP BY t.type',
          variables: [Variable.withString(profileId)],
          readsFrom: {
            _database.transactions,
            _database.categories,
            _database.scheduleOccurrences,
          },
        )
        .watch()
        .map(
          (rows) => {
            for (final row in rows)
              TransactionType.values.byName(row.read<String>('type')): row
                  .read<String>('category_id'),
          },
        );
  }

  Set<TableInfo<Table, Object?>> get _tables => {
    _database.transactions,
    _database.categories,
    _database.profiles,
  };

  TransactionTotals _totalsFrom(List<QueryRow> rows) {
    BigInt? income, expense, savings, expenseFromSavings;
    DateTime? first, last;
    var incomeN = 0, expenseN = 0, savingsN = 0;
    for (final r in rows) {
      final n = r.read<int>('n');
      final rowFirst = fromWallClockMillis(r.read<int>('first_at'));
      final rowLast = fromWallClockMillis(r.read<int>('last_at'));
      if (first == null || rowFirst.isBefore(first)) first = rowFirst;
      if (last == null || rowLast.isAfter(last)) last = rowLast;
      switch (TransactionType.values.byName(r.read<String>('type'))) {
        case TransactionType.income:
          income = _exactSum(r);
          incomeN = n;
        case TransactionType.expense:
          expense = _exactSum(r);
          expenseFromSavings = _exactSum(r, prefix: 'savings_');
          expenseN = n;
        case TransactionType.savings:
          savings = _exactSum(r);
          savingsN = n;
      }
    }
    return TransactionTotals(
      income: income,
      expense: expense,
      savings: savings,
      expenseFromSavings: expenseFromSavings,
      incomeCount: incomeN,
      expenseCount: expenseN,
      savingsCount: savingsN,
      firstOccurredAt: first,
      lastOccurredAt: last,
    );
  }

  BigInt _exactSum(QueryRow row, {String prefix = ''}) =>
      BigInt.from(row.read<int>('${prefix}hi')) * BigInt.from(1000000) +
      BigInt.from(row.read<int>('${prefix}lo'));

  ({String sql, List<Variable> variables}) _where(
    String profileId,
    TransactionFilter filter,
  ) {
    final clauses = <String>['t.profile_id = ?', 't.deleted_at IS NULL'];
    final vars = <Variable>[Variable.withString(profileId)];
    if (filter.start != null) {
      clauses.add('t.occurred_at >= ?');
      vars.add(Variable.withInt(toWallClockMillis(filter.start!)));
    }
    if (filter.end != null) {
      clauses.add('t.occurred_at < ?');
      vars.add(Variable.withInt(toWallClockMillis(filter.end!)));
    }
    if (filter.type != null) {
      clauses.add('t.type = ?');
      vars.add(Variable.withString(filter.type!.name));
    }
    if (filter.categoryIds.isNotEmpty) {
      clauses.add(
        't.category_id IN (${List.filled(filter.categoryIds.length, '?').join(', ')})',
      );
      vars.addAll(filter.categoryIds.map(Variable.withString));
    }
    final query = filter.query.toLowerCase();
    if (query.isNotEmpty) {
      final parts = <String>[];
      // SQLite's lower() only folds ASCII, so fold the query's other letters.
      final folds = {
        for (final rune in query.runes)
          if (rune > 127) String.fromCharCode(rune),
      }.where((letter) => letter.toUpperCase() != letter).toList();
      for (final column in const [
        't.notes',
        'COALESCE((SELECT c.name FROM categories c '
            'WHERE c.profile_id = t.profile_id '
            'AND c.category_id = t.category_id), \'\')',
      ]) {
        var folded = 'lower($column)';
        for (final letter in folds) {
          folded = 'replace($folded, ?, ?)';
          vars
            ..add(Variable.withString(letter.toUpperCase()))
            ..add(Variable.withString(letter));
        }
        parts.add('instr($folded, ?) > 0');
        vars.add(Variable.withString(query));
      }
      for (final amount in _amountQueries(query)) {
        const scale =
            '(SELECT p.currency_scale FROM profiles p '
            'WHERE p.profile_id = t.profile_id)';
        const divisor =
            'CASE $scale WHEN 0 THEN 1 WHEN 1 THEN 10 WHEN 2 THEN 100 '
            'WHEN 3 THEN 1000 ELSE 10000 END';
        parts.add(
          'instr(CAST(t.amount_minor / ($divisor) AS TEXT) || '
          'CASE WHEN $scale = 0 THEN \'\' ELSE \'.\' || '
          'substr(\'0000\' || CAST(t.amount_minor % ($divisor) AS TEXT), '
          '-$scale) END, ?) > 0',
        );
        vars.add(Variable.withString(amount));
      }
      clauses.add('(${parts.join(' OR ')})');
    }
    return (sql: 'WHERE ${clauses.join(' AND ')}', variables: vars);
  }

  /// Dot-decimal amounts [query] may mean, ignoring currency symbols, spaces and
  /// grouping separators; empty if it does not look like an amount. A comma or
  /// dot can be the decimal, so "1,250" yields both 1250 and 1.250.
  List<String> _amountQueries(String query) {
    final cleaned = query.replaceAll(RegExp(r'\s'), '');
    final text = RegExp(r'^[^\d.,]{0,3}([\d.,]*\d[\d.,]*)$')
        .firstMatch(cleaned)
        ?.group(1);
    if (text == null) return const [];
    final separator = RegExp('[.,]');
    final grouped = text.replaceAll(separator, '');
    final last = text.lastIndexOf(separator);
    if (last < 0) return [grouped];
    final whole = text.substring(0, last);
    final fraction = text.substring(last + 1);
    // A repeated separator can only be grouping.
    if (whole.contains(text[last])) return [grouped];
    return [
      '${whole.replaceAll(separator, '')}.$fraction',
      if (whole.isNotEmpty &&
          fraction.length == 3 &&
          !whole.contains(separator))
        grouped,
    ];
  }

  @override
  Future<void> save(FinancialTransaction transaction) {
    return _database.transaction(() async {
      final profile = await _database.findActiveProfile(transaction.profileId);
      final category =
          await (_database.select(_database.categories)..where(
                (row) =>
                    row.profileId.equals(transaction.profileId) &
                    row.categoryId.equals(transaction.categoryId),
              ))
              .getSingleOrNull();
      if (profile == null) {
        throw StateError('The selected profile is no longer active.');
      }
      final existing =
          await (_database.select(_database.transactions)..where(
                (row) =>
                    row.profileId.equals(transaction.profileId) &
                    row.transactionId.equals(transaction.id),
              ))
              .getSingleOrNull();
      if (existing?.savingsMonth != null ||
          transaction.savingsMonth != null ||
          transaction.categoryId == TransactionCategory.unusedMoneyId) {
        throw StateError(
          'Unused money savings are recalculated automatically. Edit the source transactions instead.',
        );
      }
      if (category?.deletedAt != null &&
          (existing == null || existing.categoryId != transaction.categoryId)) {
        throw StateError('The selected category is no longer active.');
      }
      final now = _now().toUtc().millisecondsSinceEpoch;
      await _database
          .into(_database.transactions)
          .insertOnConflictUpdate(
            TransactionsCompanion.insert(
              profileId: transaction.profileId,
              transactionId: transaction.id,
              notes: Value(transaction.notes),
              amountMinor: transaction.amountMinor,
              type: transaction.type.name,
              paidFromSavings: Value(transaction.paidFromSavings ? 1 : 0),
              categoryId: transaction.categoryId,
              occurredAt: toWallClockMillis(transaction.occurredAt),
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
              deletedAt: const Value(null),
              localRevision: Value((existing?.localRevision ?? 0) + 1),
              isSynced: const Value(0),
            ),
          );
      await LocalSavingsRepository(_database).recalculateUnusedMoney(
        transaction.profileId,
        _now(),
        changedMonths: {
          monthKey(transaction.occurredAt.toLocal()),
          if (existing != null) _storedMonth(existing.occurredAt),
        },
      );
    });
  }

  @override
  Future<void> delete({
    required String profileId,
    required String transactionId,
  }) async {
    requireId(profileId);
    requireId(transactionId);
    await _database.transaction(() async {
      final existing =
          await (_database.select(_database.transactions)..where(
                (row) =>
                    row.profileId.equals(profileId) &
                    row.transactionId.equals(transactionId),
              ))
              .getSingleOrNull();
      if (existing?.savingsMonth != null) {
        throw StateError(
          'Unused money savings are recalculated automatically. Edit the source transactions instead.',
        );
      }
      final now = _now().toUtc().millisecondsSinceEpoch;
      final count =
          await (_database.update(_database.transactions)..where(
                (row) =>
                    row.profileId.equals(profileId) &
                    row.transactionId.equals(transactionId) &
                    row.deletedAt.isNull(),
              ))
              .write(
                TransactionsCompanion.custom(
                  deletedAt: Variable(now),
                  updatedAt: Variable(now),
                  isSynced: const Constant(0),
                  localRevision:
                      _database.transactions.localRevision + const Constant(1),
                ),
              );
      if (count == 0) {
        throw StateError(
          'No active transaction found in the selected profile.',
        );
      }
      await LocalSavingsRepository(_database).recalculateUnusedMoney(
        profileId,
        _now(),
        changedMonths: {_storedMonth(existing!.occurredAt)},
      );
    });
  }

  String _storedMonth(int occurredAt) =>
      monthKey(fromWallClockMillis(occurredAt).toLocal());
}
