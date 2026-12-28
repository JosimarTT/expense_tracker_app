/// The app's theme; [system] follows the device's light or dark setting.
enum ThemeChoice { system, light, dark }

/// The app's accent and background colors.
enum PaletteChoice { honey, sage, sky }

/// App-wide settings of this device, shared by all profiles.
abstract interface class SettingsRepository {
  Stream<ThemeChoice> watchThemeChoice();
  Future<void> setThemeChoice(ThemeChoice choice);
  Stream<PaletteChoice> watchPaletteChoice();
  Future<void> setPaletteChoice(PaletteChoice choice);
}
