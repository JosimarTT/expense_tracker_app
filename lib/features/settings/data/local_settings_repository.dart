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
        ? PaletteChoice.honey
        : PaletteChoice.values.byName(row.palette),
  );

  @override
  Future<void> setPaletteChoice(PaletteChoice choice) =>
      _save(AppSettingsCompanion(palette: Value(choice.name)));

  Stream<AppSetting?> _watch() =>
      _database.select(_database.appSettings).watchSingleOrNull();

  /// Changes only the columns present in [changes].
  Future<void> _save(AppSettingsCompanion changes) => _database
      .into(_database.appSettings)
      .insertOnConflictUpdate(
        changes.copyWith(settingsId: const Value(_settingsId)),
      );
}
