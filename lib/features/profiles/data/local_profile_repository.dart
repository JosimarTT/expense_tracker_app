import 'package:drift/drift.dart';

import '../../../core/errors/user_error.dart';
import '../../../core/ids/require_id.dart';
import '../../../core/database/app_database.dart';
import '../../../core/money/currency.dart';
import '../../transactions/domain/financial_transaction.dart';
import '../domain/category.dart';
import '../domain/profile.dart';

class LocalProfileRepository implements ProfileRepository {
  LocalProfileRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<List<LocalProfile>> watchProfiles() {
    final query = _database.select(_database.profiles)
      ..where((row) => row.deletedAt.isNull())
      ..orderBy([(row) => OrderingTerm.asc(row.createdAt)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          LocalProfile(
            id: row.profileId,
            name: row.name,
            currencyCode: row.currencyCode,
            currencyScale: row.currencyScale,
            autoSavings: row.autoSavings == 1,
            avatar: ProfileAvatar.values.byName(row.avatarKey),
          ),
      ],
    );
  }

  @override
  Future<void> create(
    LocalProfile profile, {
    String Function(String categoryId)? categoryName,
  }) {
    if (profile.id.trim().isEmpty || profile.name.trim().isEmpty) {
      throw ArgumentError('Profile name and identifier are required.');
    }
    final currency = Currency.fromCode(profile.currencyCode);
    if (profile.currencyScale != currency.scale) {
      throw ArgumentError(
        '${currency.code} requires ${currency.scale} decimal places.',
      );
    }
    return _database.transaction(() async {
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      await _database
          .into(_database.profiles)
          .insert(
            ProfilesCompanion.insert(
              profileId: profile.id,
              name: profile.name.trim(),
              avatarKey: Value(profile.avatar.name),
              currencyCode: profile.currencyCode,
              currencyScale: profile.currencyScale,
              createdAt: now,
              updatedAt: now,
            ),
          );
      for (final category in _starterCategories) {
        await _database
            .into(_database.categories)
            .insert(
              CategoriesCompanion.insert(
                profileId: profile.id,
                categoryId: category.id,
                name: categoryName?.call(category.id) ?? category.name,
                type: category.type.name,
                iconKey: Value(category.iconKey),
                colorArgb: Value(category.colorArgb),
                defaultBudgetBucket: Value(category.defaultBudgetBucket),
                createdAt: now,
                updatedAt: now,
              ),
            );
      }
    });
  }

  @override
  Future<void> update({
    required String profileId,
    required String name,
    required ProfileAvatar avatar,
  }) {
    requireId(profileId);
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Profile name is required.');
    }
    return _database.transaction(() async {
      final profile = await _database.findActiveProfile(profileId);
      if (profile == null) {
        throw const ProblemError(Problem.profileMissing);
      }
      if (profile.name == trimmed && profile.avatarKey == avatar.name) return;
      await (_database.update(
        _database.profiles,
      )..where((row) => row.profileId.equals(profileId))).write(
        ProfilesCompanion(
          name: Value(trimmed),
          avatarKey: Value(avatar.name),
          updatedAt: Value(DateTime.now().toUtc().millisecondsSinceEpoch),
          localRevision: Value(profile.localRevision + 1),
          isSynced: const Value(0),
        ),
      );
    });
  }

  static const _starterCategories = [
    TransactionCategory(
      id: 'investments',
      name: 'Investments',
      type: TransactionType.savings,
      iconKey: 'work',
      colorArgb: 0xFFA3D3A8,
      defaultBudgetBucket: null,
    ),
    TransactionCategory(
      id: 'retirement',
      name: 'Retirement',
      type: TransactionType.savings,
      iconKey: 'home',
      colorArgb: 0xFF93B7E0,
      defaultBudgetBucket: null,
    ),
    TransactionCategory(
      id: 'emergency_fund',
      name: 'Emergency fund',
      type: TransactionType.savings,
      iconKey: 'health_and_safety',
      colorArgb: 0xFF8CCFCB,
      defaultBudgetBucket: null,
    ),
    TransactionCategory(
      id: TransactionCategory.unusedMoneyId,
      name: 'Unused money',
      type: TransactionType.savings,
      iconKey: 'payments',
      colorArgb: 0xFFA3D3A8,
      defaultBudgetBucket: null,
    ),
    TransactionCategory(
      id: 'salary',
      name: 'Salary',
      type: TransactionType.income,
      iconKey: 'payments',
      colorArgb: 0xFFA3D3A8,
      defaultBudgetBucket: null,
    ),
    TransactionCategory(
      id: 'other_income',
      name: 'Other income',
      type: TransactionType.income,
      iconKey: 'payments',
      colorArgb: 0xFFC5CC7E,
      defaultBudgetBucket: null,
    ),
    TransactionCategory(
      id: 'housing',
      name: 'Housing',
      type: TransactionType.expense,
      iconKey: 'home',
      colorArgb: 0xFF93B7E0,
      defaultBudgetBucket: 'needs',
    ),
    TransactionCategory(
      id: 'groceries',
      name: 'Groceries',
      type: TransactionType.expense,
      iconKey: 'grocery',
      colorArgb: 0xFFA3D3A8,
      defaultBudgetBucket: 'needs',
    ),
    TransactionCategory(
      id: 'transport',
      name: 'Transport',
      type: TransactionType.expense,
      iconKey: 'directions_car',
      colorArgb: 0xFF8CCFCB,
      defaultBudgetBucket: 'needs',
    ),
    TransactionCategory(
      id: 'dining',
      name: 'Dining out',
      type: TransactionType.expense,
      iconKey: 'restaurant',
      colorArgb: 0xFFF9BE85,
      defaultBudgetBucket: 'wants',
    ),
    TransactionCategory(
      id: 'entertainment',
      name: 'Entertainment',
      type: TransactionType.expense,
      iconKey: 'movie',
      colorArgb: 0xFFCFB3E6,
      defaultBudgetBucket: 'wants',
    ),
    TransactionCategory(
      id: 'other_expense',
      name: 'Other expense',
      type: TransactionType.expense,
      iconKey: 'category',
      colorArgb: 0xFFBDBAB6,
      defaultBudgetBucket: 'wants',
    ),
  ];

  @override
  Future<void> deletePermanently(String profileId) {
    requireId(profileId);
    return _database.transaction(() async {
      final exists = await (_database.select(
        _database.profiles,
      )..where((row) => row.profileId.equals(profileId))).getSingleOrNull();
      if (exists == null) {
        throw const ProblemError(Problem.profileMissing);
      }
      await (_database.delete(
        _database.scheduleOccurrences,
      )..where((row) => row.profileId.equals(profileId))).go();
      await (_database.delete(
        _database.transactionSchedules,
      )..where((row) => row.profileId.equals(profileId))).go();
      await (_database.delete(
        _database.budgetBuckets,
      )..where((row) => row.profileId.equals(profileId))).go();
      await (_database.delete(
        _database.budgets,
      )..where((row) => row.profileId.equals(profileId))).go();
      await (_database.delete(
        _database.transactions,
      )..where((row) => row.profileId.equals(profileId))).go();
      await (_database.delete(
        _database.categories,
      )..where((row) => row.profileId.equals(profileId))).go();
      final deleted = await (_database.delete(
        _database.profiles,
      )..where((row) => row.profileId.equals(profileId))).go();
      if (deleted != 1) {
        throw StateError('The profile was not deleted.');
      }
    });
  }
}
