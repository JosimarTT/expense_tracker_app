import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart' hide TransactionSchedule;
import '../core/ids/id_generator.dart';
import 'today_provider.dart';
import '../features/backup/data/file_picker_backup_files.dart';
import '../features/backup/data/local_backup_repository.dart';
import '../features/backup/domain/backup_repository.dart';
import '../features/budgets/data/local_budget_repository.dart';
import '../features/budgets/domain/budget_repository.dart';
import '../features/budgets/domain/budget_rule.dart';
import '../features/profiles/data/local_category_repository.dart';
import '../features/profiles/data/local_profile_repository.dart';
import '../features/profiles/domain/category.dart';
import '../features/profiles/domain/profile.dart';
import '../features/savings/data/local_savings_repository.dart';
import '../features/savings/domain/savings_repository.dart';
import '../features/schedules/data/local_reminder_notifications.dart';
import '../features/schedules/data/local_schedule_repository.dart';
import '../features/schedules/domain/due_reminder.dart';
import '../features/schedules/domain/transaction_schedule.dart';
import '../features/settings/data/local_settings_repository.dart';
import '../features/settings/domain/settings_repository.dart';
import '../features/transactions/data/local_transaction_import_repository.dart';
import '../features/transactions/data/local_transaction_repository.dart';
import '../features/transactions/domain/financial_transaction.dart';
import '../features/transactions/domain/transaction_filter.dart';
import '../features/transactions/domain/transaction_import.dart';
import '../features/transactions/domain/transaction_repository.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(() => unawaited(database.close()));
  return database;
});

final idGeneratorProvider = Provider<IdGenerator>((ref) => UuidV7IdGenerator());

final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => LocalScheduleRepository(
    ref.watch(databaseProvider),
    ref.watch(idGeneratorProvider),
  ),
);

final savingsRepositoryProvider = Provider<SavingsRepository>(
  (ref) => LocalSavingsRepository(
    ref.watch(databaseProvider),
    ids: ref.watch(idGeneratorProvider),
  ),
);

final schedulesProvider = StreamProvider.autoDispose
    .family<List<TransactionSchedule>, String>(
      (ref, profileId) =>
          ref.watch(scheduleRepositoryProvider).watchSchedules(profileId),
    );

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => LocalTransactionRepository(ref.watch(databaseProvider)),
);

final transactionImportRepositoryProvider =
    Provider<TransactionImportRepository>(
      (ref) => LocalTransactionImportRepository(
        ref.watch(databaseProvider),
        ref.watch(idGeneratorProvider),
      ),
    );

/// All savings not yet spent, over every date.
final savingsLeftProvider = StreamProvider.autoDispose.family<BigInt, String>(
  (ref, profileId) => ref
      .watch(transactionRepositoryProvider)
      .watchTotals(profileId, TransactionFilter())
      .map((totals) => totals.savingsLeft),
);

/// Savings per category, over every date or only those before [before].
final savingsByCategoryProvider = StreamProvider.autoDispose
    .family<Map<String, BigInt>, ({String profileId, DateTime? before})>(
      (ref, key) => ref
          .watch(transactionRepositoryProvider)
          .watchCategoryTotals(
            key.profileId,
            TransactionType.savings,
            TransactionFilter(end: key.before),
          ),
    );

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => LocalProfileRepository(ref.watch(databaseProvider)),
);

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => LocalCategoryRepository(ref.watch(databaseProvider)),
);

final budgetRepositoryProvider = Provider<BudgetRepository>(
  (ref) => LocalBudgetRepository(ref.watch(databaseProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => LocalSettingsRepository(ref.watch(databaseProvider)),
);

final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) => LocalBackupRepository(ref.watch(databaseProvider)),
);

final backupFilesProvider = Provider<BackupFiles>(
  (ref) => FilePickerBackupFiles(),
);

final themeChoiceProvider = StreamProvider<ThemeChoice>(
  (ref) => ref.watch(settingsRepositoryProvider).watchThemeChoice(),
);

final languageChoiceProvider = StreamProvider<LanguageChoice>(
  (ref) => ref.watch(settingsRepositoryProvider).watchLanguageChoice(),
);

final paletteChoiceProvider = StreamProvider<PaletteChoice>(
  (ref) => ref.watch(settingsRepositoryProvider).watchPaletteChoice(),
);

final activeProfileIdProvider = StreamProvider<String?>(
  (ref) => ref.watch(settingsRepositoryProvider).watchActiveProfileId(),
);

final profilesProvider = StreamProvider<List<LocalProfile>>(
  (ref) => ref.watch(profileRepositoryProvider).watchProfiles(),
);

final categoriesProvider = StreamProvider.autoDispose
    .family<List<TransactionCategory>, String>(
      (ref, profileId) =>
          ref.watch(categoryRepositoryProvider).watchCategories(profileId),
    );

final budgetsProvider = StreamProvider.autoDispose
    .family<List<BudgetRule>, String>(
      (ref, profileId) =>
          ref.watch(budgetRepositoryProvider).watchBudgets(profileId),
    );

final dueRemindersEnabledProvider = StreamProvider<bool>(
  (ref) => ref.watch(settingsRepositoryProvider).watchDueReminders(),
);

final reminderNotificationsProvider = Provider<ReminderNotifications>(
  (ref) => LocalReminderNotifications(),
);

/// Whether the phone lets the app show notifications.
final notificationsAllowedProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(reminderNotificationsProvider).allowed(),
);

/// The reminders the phone should hold, over every profile. Null while loading,
/// so that a partial list never replaces the phone's.
final dueReminderPlanProvider =
    Provider.autoDispose<({bool enabled, List<DueReminder> reminders})?>((ref) {
      final enabled = ref.watch(dueRemindersEnabledProvider).value;
      if (enabled == null) return null;
      if (!enabled) return (enabled: false, reminders: const []);
      final profiles = ref.watch(profilesProvider).value;
      if (profiles == null) return null;
      final schedules = <LocalProfile, List<TransactionSchedule>>{};
      var loading = false;
      // Every profile is watched at once, so that they load together.
      for (final profile in profiles) {
        final loaded = ref.watch(schedulesProvider(profile.id)).value;
        if (loaded == null) {
          loading = true;
        } else {
          schedules[profile] = loaded;
        }
      }
      // A new day drops the reminders of the day before.
      ref.watch(todayProvider);
      if (loading) return null;
      return (
        enabled: true,
        reminders: dueReminders(schedules: schedules, now: clock.now()),
      );
    });
