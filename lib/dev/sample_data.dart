import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/dates/calendar_date.dart';
import '../core/money/minor_units.dart';
import '../app/providers.dart';
import '../core/database/app_database.dart'
    hide BudgetBucket, TransactionSchedule;
import '../core/database/wall_clock.dart';
import '../core/money/currency.dart';
import '../features/budgets/domain/budget_rule.dart';
import '../features/profiles/domain/profile.dart';
import '../features/schedules/domain/transaction_schedule.dart';
import '../features/transactions/domain/financial_transaction.dart';
import '../features/profiles/domain/category.dart';

enum DebugData {
  /// No profiles, so the app opens on the welcome screen.
  empty,

  /// Years of realistic data for every feature, plus a profile of edge cases.
  data;

  static DebugData parse(String name) => values.firstWhere(
    (value) => value.name == name,
    orElse: () => throw ArgumentError.value(
      name,
      'DATA',
      'Use one of: ${values.map((value) => value.name).join(', ')}.',
    ),
  );
}

/// Erases the container's database and rebuilds it with [data].
Future<void> prepareDebugData(
  ProviderContainer container,
  DebugData data,
  DateTime now,
) async {
  final database = container.read(databaseProvider);
  await resetDatabase(database);
  if (data == DebugData.empty) return;
  final seeder = _Seeder(container, database, now);
  await database.transaction(() async {
    await seeder.personal();
    await seeder.edgeCases();
  });
}

/// Drops every table and recreates the current schema, so it also repairs a
/// database left over from an older schema.
Future<void> resetDatabase(AppDatabase database) async {
  // SQLite ignores this pragma inside a transaction.
  await database.customStatement('PRAGMA foreign_keys = OFF');
  try {
    await database.transaction(() async {
      final tables = await database
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name NOT LIKE 'sqlite~_%' ESCAPE '~'",
          )
          .get();
      for (final table in tables) {
        await database.customStatement(
          'DROP TABLE "${table.read<String>('name')}"',
        );
      }
      await Migrator(database).createAll();
    });
  } finally {
    await database.customStatement('PRAGMA foreign_keys = ON');
  }
}

class _Seeder {
  _Seeder(this._container, this._database, this._now);

  final ProviderContainer _container;
  final AppDatabase _database;
  final DateTime _now;

  /// Fixed seed: the same day always gives the same data.
  final _random = Random(14);
  final _entries = <FinancialTransaction>[];
  var _nextId = 0;

  DateTime get _today => DateTime(_now.year, _now.month, _now.day);

  DateTime _daysFromToday(int days) =>
      DateTime(_now.year, _now.month, _now.day + days);

  /// First day of the month [offset] months from the current one.
  DateTime _month(int offset) => DateTime(_now.year, _now.month + offset);

  int _between(int min, int max) => min + _random.nextInt(max - min + 1);

  T _pick<T>(List<T> values) => values[_random.nextInt(values.length)];

  String _id(String prefix) => 'dev-$prefix-${_nextId++}';

  Future<String> _profile(
    String name,
    String currencyCode,
    ProfileAvatar avatar,
  ) async {
    final id = _id('profile');
    await _container
        .read(profileRepositoryProvider)
        .create(
          LocalProfile(
            id: id,
            name: name,
            currencyCode: currencyCode,
            currencyScale: Currency.fromCode(currencyCode).scale,
            avatar: avatar,
          ),
        );
    return id;
  }

  Future<String> _category(
    String profileId,
    String name, {
    required String iconKey,
    required int colorArgb,
    TransactionType type = TransactionType.expense,
    String? bucket,
    int? monthlyLimitMinor,
    int? goalMinor,
  }) async {
    final id = _id('category');
    await _container
        .read(categoryRepositoryProvider)
        .save(
          profileId,
          TransactionCategory(
            id: id,
            name: name,
            type: type,
            iconKey: iconKey,
            colorArgb: colorArgb,
            defaultBudgetBucket: bucket,
            monthlyLimitMinor: monthlyLimitMinor,
            goalMinor: goalMinor,
          ),
        );
    return id;
  }

  /// Queues an entry for [_saveEntries] and returns its ID.
  String _entry(
    String profileId,
    DateTime occurredAt,
    int amountMinor,
    String categoryId, {
    TransactionType type = TransactionType.expense,
    String notes = '',
    bool paidFromSavings = false,
  }) {
    final id = _id('entry');
    _entries.add(
      FinancialTransaction(
        id: id,
        profileId: profileId,
        notes: notes,
        amountMinor: amountMinor,
        type: type,
        categoryId: categoryId,
        occurredAt: occurredAt,
        paidFromSavings: paidFromSavings,
      ),
    );
    return id;
  }

  /// Writes queued entries in one batch. Saving 10,000 through the repository
  /// would run several queries for each one.
  Future<void> _saveEntries() async {
    final timestamp = _now.toUtc().millisecondsSinceEpoch;
    await _database.batch(
      (batch) => batch.insertAll(_database.transactions, [
        for (final entry in _entries)
          TransactionsCompanion.insert(
            profileId: entry.profileId,
            transactionId: entry.id,
            notes: Value(entry.notes),
            amountMinor: entry.amountMinor,
            type: entry.type.name,
            categoryId: entry.categoryId,
            occurredAt: toWallClockMillis(entry.occurredAt),
            paidFromSavings: Value(entry.paidFromSavings ? 1 : 0),
            createdAt: timestamp,
            updatedAt: timestamp,
          ),
      ]),
    );
    _entries.clear();
  }

  Future<void> _budget(
    String profileId,
    DateTime month, {
    String name = 'Monthly budget',
    int needs = 5000,
    int wants = 3000,
  }) => _container
      .read(budgetRepositoryProvider)
      .save(
        BudgetRule(
          id: _id('budget'),
          profileId: profileId,
          name: name,
          month: month,
          buckets: [
            BudgetBucket(id: 'needs', name: 'Needs', allocationBps: needs),
            BudgetBucket(id: 'wants', name: 'Wants', allocationBps: wants),
            BudgetBucket(
              id: 'savings',
              name: 'Savings',
              allocationBps: 10000 - needs - wants,
            ),
          ],
        ),
      );

  Future<String> _schedule(
    String profileId,
    String name,
    int amountMinor,
    String categoryId,
    DateTime startDate, {
    TransactionType type = TransactionType.expense,
    RepeatUnit repeatUnit = RepeatUnit.month,
    DateTime? endDate,
    bool automatic = false,
    String notes = '',
  }) async {
    final id = _id('schedule');
    await _container
        .read(scheduleRepositoryProvider)
        .save(
          TransactionSchedule(
            id: id,
            profileId: profileId,
            name: name,
            notes: notes,
            amountMinor: amountMinor,
            type: type,
            categoryId: categoryId,
            startDate: startDate,
            endDate: endDate,
            repeatUnit: repeatUnit,
            automatic: automatic,
          ),
        );
    return id;
  }

  Future<void> personal() async {
    const months = 60;
    final id = await _profile('Personal', 'USD', ProfileAvatar.neko);
    final utilities = await _category(
      id,
      'Utilities',
      iconKey: 'bolt',
      colorArgb: 0xFFF8DC8C,
      bucket: 'needs',
      monthlyLimitMinor: 25000,
    );
    final pets = await _category(
      id,
      'Pets',
      iconKey: 'pets',
      colorArgb: 0xFFCDAE92,
      bucket: 'needs',
      monthlyLimitMinor: 10000,
    );
    final travel = await _category(
      id,
      'Travel',
      iconKey: 'flight',
      colorArgb: 0xFFEBA9C4,
      bucket: 'wants',
    );
    // One open goal with a date and, below, one reached goal without.
    await _container
        .read(categoryRepositoryProvider)
        .save(
          id,
          TransactionCategory(
            id: 'emergency_fund',
            name: 'Emergency fund',
            type: TransactionType.savings,
            iconKey: 'health_and_safety',
            colorArgb: 0xFF8CCFCB,
            defaultBudgetBucket: null,
            goalMinor: 1500000,
            goalDate: calendarDate(_month(18)),
          ),
        );
    final vacation = await _category(
      id,
      'Vacation',
      type: TransactionType.savings,
      iconKey: 'flight',
      colorArgb: 0xFFEBA9C4,
      goalMinor: 150000,
    );
    for (var offset = -3; offset < 0; offset++) {
      _entry(
        id,
        _month(offset),
        50000,
        vacation,
        type: TransactionType.savings,
      );
    }
    final climbing = await _category(
      id,
      'Climbing gym',
      iconKey: 'fitness_center',
      colorArgb: 0xFF8F93DC,
      bucket: 'wants',
    );
    final freelance = await _category(
      id,
      'Freelance',
      type: TransactionType.income,
      iconKey: 'work',
      colorArgb: 0xFFC5CC7E,
    );

    for (var offset = 1 - months; offset <= 0; offset++) {
      final month = _month(offset);
      final days = DateTime(month.year, month.month + 1, 0).day;

      // Leaves out the part of the current month that has not happened yet.
      void add(
        int day,
        int amountMinor,
        String categoryId, {
        TransactionType type = TransactionType.expense,
        String notes = '',
      }) {
        final date = DateTime(
          month.year,
          month.month,
          day,
          _between(8, 21),
          _random.nextInt(60),
        );
        if (date.isAfter(_now)) return;
        _entry(id, date, amountMinor, categoryId, type: type, notes: notes);
      }

      void several(
        int count,
        int min,
        int max,
        String categoryId,
        List<String> notes,
      ) {
        for (var i = 0; i < count; i++) {
          add(
            _between(1, days),
            _between(min, max),
            categoryId,
            notes: _pick(notes),
          );
        }
      }

      add(1, 520000, 'salary', type: TransactionType.income, notes: 'Paycheck');
      if (offset % 3 == 0) {
        add(
          _between(5, 25),
          _between(20000, 90000),
          freelance,
          type: TransactionType.income,
          notes: 'Website project',
        );
      }
      add(2, 30000, 'investments', type: TransactionType.savings);
      add(3, 15000, 'emergency_fund', type: TransactionType.savings);
      add(2, 135000, 'housing', notes: 'Rent');
      add(12, _between(7000, 14000), utilities, notes: 'Electricity');
      add(15, 4500, utilities, notes: 'Internet');
      several(8, 2500, 11000, 'groceries', const [
        'Weekly shop',
        'Farmers market',
        'Bakery',
        '',
      ]);
      several(6, 250, 4500, 'transport', const ['Bus', 'Fuel', 'Taxi']);
      several(7, 900, 6500, 'dining', const [
        'Lunch',
        'Café',
        'Dinner with friends',
        'Pizza',
      ]);
      several(2, 1200, 6000, 'entertainment', const ['Cinema', 'Concert']);
      several(1, 1500, 9000, pets, const ['Cat food', 'Vet']);
      // Small purchases bring the total to about 10,000 entries, enough to
      // exercise paging and speed.
      several(75, 100, 900, 'dining', const ['Coffee', 'Snack', 'Tea']);
      several(70, 100, 900, 'transport', const ['Metro', 'Parking', 'Bus']);
      several(1, 800, 5000, 'other_expense', const ['Gift', '']);
      if (offset < -9) several(3, 1800, 1800, climbing, const ['Day pass']);
      // Overspends the month, so it leaves no unused money.
      if (offset % 5 == 3) {
        add(18, 320000, travel, notes: 'Flights and hotel');
      }
    }
    _entry(id, _now, 675, 'dining', notes: 'Coffee');
    // Puts Pets over its monthly limit.
    _entry(id, _now, 18000, pets, notes: 'Vet');
    _entry(
      id,
      _now.subtract(const Duration(minutes: 1)),
      129900,
      'other_expense',
      notes: 'New laptop',
      paidFromSavings: true,
    );
    final duplicates = [
      for (var days = 10; days <= 30; days += 10)
        _entry(id, _daysFromToday(-days), 1999, 'dining', notes: 'Duplicate'),
    ];
    await _saveEntries();
    for (final duplicate in duplicates) {
      await _container
          .read(transactionRepositoryProvider)
          .delete(profileId: id, transactionId: duplicate);
    }
    await _container
        .read(categoryRepositoryProvider)
        .setArchived(profileId: id, categoryId: climbing, archived: true);

    for (var offset = 1 - months; offset <= 0; offset++) {
      if (offset == -4 || offset == -11) continue;
      await _budget(
        id,
        _month(offset),
        needs: offset < -6 ? 5000 : 5500,
        wants: offset < -6 ? 3000 : 2500,
      );
    }

    // Post the ended schedule first: the automatic one below must still be
    // waiting when the app starts.
    final schedules = _container.read(scheduleRepositoryProvider);
    await _schedule(
      id,
      'Online course',
      4900,
      'entertainment',
      _month(-5),
      endDate: _month(-3),
      automatic: true,
    );
    await schedules.postDueAutomatic(id, _now);
    await _schedule(
      id,
      'Music streaming',
      1099,
      'entertainment',
      _month(-2),
      automatic: true,
    );
    await _schedule(id, 'Phone plan', 3500, utilities, _today);
    await _schedule(
      id,
      'Cleaning service',
      6000,
      'housing',
      _daysFromToday(-23),
      repeatUnit: RepeatUnit.week,
    );
    await _schedule(
      id,
      'Retirement contribution',
      20000,
      'retirement',
      _month(1),
      type: TransactionType.savings,
      automatic: true,
    );
    await _schedule(
      id,
      'Concert tickets',
      12000,
      'entertainment',
      _daysFromToday(20),
      repeatUnit: RepeatUnit.once,
    );
    final paused = await _schedule(
      id,
      'Magazine',
      799,
      'entertainment',
      _daysFromToday(-30),
      repeatUnit: RepeatUnit.week,
    );
    await schedules.setPaused(profileId: id, scheduleId: paused, paused: true);

    final savings = _container.read(savingsRepositoryProvider);
    await savings.setAutoSavings(id, true, _month(1 - months));
    await savings.recalculateUnusedMoney(id, _now);
  }

  /// Automatic savings must stay off: unused money above the 64-bit limit is
  /// rejected.
  Future<void> edgeCases() async {
    final id = await _profile(
      'Edge cases with a very long profile name, accents (Żółć) and emoji 🧾',
      'JPY',
      ProfileAvatar.kuma,
    );
    final long = await _category(
      id,
      'Überraschungsgeschenke für die ganze Großfamilie',
      iconKey: 'shopping_bag',
      colorArgb: 0xFFF79C8C,
      bucket: 'wants',
    );
    final accents = await _category(
      id,
      'Éducation 🎓 & niñería',
      iconKey: 'school',
      colorArgb: 0xFFC5CC7E,
      bucket: 'needs',
    );
    final huge = _month(-2);
    final noIncome = _month(-1);
    final current = _month(0);

    _entry(id, DateTime(1926, 1, 1), 125, 'groceries', notes: 'Oldest entry');
    _entry(id, DateTime(2024, 2, 29, 12), 2900, 'dining', notes: 'Leap day');
    _entry(id, DateTime(2199, 12, 31, 23, 59), 990000, 'other_expense');

    for (var i = 0; i < 3; i++) {
      _entry(id, huge, maxMinorUnits, 'salary', type: TransactionType.income);
    }
    _entry(id, huge, maxMinorUnits, 'housing');
    _entry(id, huge, maxMinorUnits, 'dining');
    _entry(id, huge, 1, 'groceries', notes: 'Smallest amount');

    _entry(id, noIncome, 1000, 'groceries', notes: 'First minute');
    _entry(id, noIncome, 5000, 'investments', type: TransactionType.savings);
    _entry(
      id,
      current.subtract(const Duration(minutes: 1)),
      2000,
      'dining',
      notes: 'Last minute',
    );

    _entry(id, current, 250000, 'salary', type: TransactionType.income);
    _entry(id, current, 30000, 'investments', type: TransactionType.savings);
    _entry(id, current, 10000, 'emergency_fund', type: TransactionType.savings);
    _entry(
      id,
      current,
      18500,
      long,
      notes: List.filled(12, 'A very long note that keeps going.').join(' '),
    );
    _entry(id, current, 4200, long, notes: 'Donaudampfschifffahrt' * 6);
    _entry(id, current, 1850, accents, notes: 'ÁRBOL, crème brûlée 🍮 日本語');
    await _saveEntries();

    const longName =
        'Extraordinarily long name for the shared household account';
    await _budget(id, huge);
    await _budget(id, noIncome);
    await _budget(id, current, name: longName);
    await _schedule(id, longName, 987654321, long, _today);
    await _schedule(
      id,
      'Every 31st',
      1500,
      'housing',
      DateTime(_now.year - 1, 12, 31),
    );
    await _schedule(
      id,
      'In 2199',
      1500,
      'housing',
      DateTime(2199, 12, 31),
      repeatUnit: RepeatUnit.once,
    );
  }
}
