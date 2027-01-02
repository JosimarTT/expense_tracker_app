/// The app's theme; [system] follows the device's light or dark setting.
enum ThemeChoice { system, light, dark }

/// The app's accent and background colors, in the order offered; [sky] is the
/// default.
enum PaletteChoice { sky, honey, sage }

/// The app's language; [system] follows the phone's.
enum LanguageChoice {
  system(null),
  english('en'),
  spanish('es');

  const LanguageChoice(this.code);

  /// The language code, null to follow the phone.
  final String? code;
}

/// App-wide settings of this device, shared by all profiles.
abstract interface class SettingsRepository {
  Stream<ThemeChoice> watchThemeChoice();
  Future<void> setThemeChoice(ThemeChoice choice);
  Stream<PaletteChoice> watchPaletteChoice();
  Future<void> setPaletteChoice(PaletteChoice choice);

  Stream<LanguageChoice> watchLanguageChoice();
  Future<void> setLanguageChoice(LanguageChoice choice);

  /// The last selected profile; null if none is saved or it was deleted.
  Stream<String?> watchActiveProfileId();
  Future<void> setActiveProfileId(String profileId);

  /// Whether to notify on the day a planned entry is due; off by default.
  Stream<bool> watchDueReminders();
  Future<void> setDueReminders(bool enabled);
}
