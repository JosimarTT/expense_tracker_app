import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/settings_repository.dart';

const _settingsId = 1;

class LocalSettingsRepository implements SettingsRepository {
  LocalSettingsRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<ThemeChoice> watchThemeChoice() => _watch().map(
    (row) => row == null
        ? ThemeChoice.system
        : ThemeChoice.values.byName(row.themeMode),
  );

  @override
  Future<void> setThemeChoice(ThemeChoice choice) =>
      _save(AppSettingsCompanion(themeMode: Value(choice.name)));

  @override
  Stream<PaletteChoice> watchPaletteChoice() => _watch().map(
    (row) => row == null
        ? PaletteChoice.sky
        : PaletteChoice.values.byName(row.palette),
  );

  @override
  Future<void> setPaletteChoice(PaletteChoice choice) =>
      _save(AppSettingsCompanion(palette: Value(choice.name)));

  @override
  Stream<LanguageChoice> watchLanguageChoice() => _watch().map(
    (row) => LanguageChoice.values.firstWhere(
      (choice) => choice.code == row?.language,
    ),
  );

  @override
  Future<void> setLanguageChoice(LanguageChoice choice) =>
      _save(AppSettingsCompanion(language: Value(choice.code)));

  @override
  Stream<String?> watchActiveProfileId() =>
      _watch().map((row) => row?.activeProfileId);

  @override
  Future<void> setActiveProfileId(String profileId) =>
      _save(AppSettingsCompanion(activeProfileId: Value(profileId)));

  @override
  Stream<bool> watchDueReminders() =>
      _watch().map((row) => row?.dueReminders == 1);

  @override
  Future<void> setDueReminders(bool enabled) =>
      _save(AppSettingsCompanion(dueReminders: Value(enabled ? 1 : 0)));

  Stream<AppSetting?> _watch() =>
      _database.select(_database.appSettings).watchSingleOrNull();

  /// Changes only the columns present in [changes].
  Future<void> _save(AppSettingsCompanion changes) => _database
      .into(_database.appSettings)
      .insertOnConflictUpdate(
        changes.copyWith(settingsId: const Value(_settingsId)),
      );
}
