import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/settings_repository.dart';

const _settingsId = 1;

class LocalSettingsRepository implements SettingsRepository {
  LocalSettingsRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<ThemeChoice> watchThemeChoice() => _database
      .select(_database.appSettings)
      .watchSingleOrNull()
      .map(
        (row) => row == null
            ? ThemeChoice.system
            : ThemeChoice.values.byName(row.themeMode),
      );

  @override
  Future<void> setThemeChoice(ThemeChoice choice) => _database
      .into(_database.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(
          settingsId: const Value(_settingsId),
          themeMode: choice.name,
        ),
      );
}
