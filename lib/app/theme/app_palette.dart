import 'package:material_ui/material_ui.dart';

import '../../features/settings/domain/settings_repository.dart';

/// The accent and surface colors that change with the chosen palette. Text and
/// semantic colors are shared by all palettes and live in `AppColors`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette._({
    required this.primary,
    required this.primaryLight,
    required this.primarySubtle,
    required this.primaryDark,
    required this.progress,
    required this.noticeBorder,
    required this.scaffoldBg,
    required this.surfaceWarm,
    required this.borderLight,
    required this.borderInput,
    required this.darkScaffoldBg,
    required this.darkSurface,
    required this.darkSurfaceWarm,
    required this.darkBorder,
    required this.darkChipSelected,
  });

  factory AppPalette.of(PaletteChoice choice) => switch (choice) {
    PaletteChoice.honey => honey,
    PaletteChoice.sage => sage,
    PaletteChoice.sky => sky,
  };

  static const honey = AppPalette._(
    primary: Color(0xFFFDC46A),
    primaryLight: Color(0xFFFAE6BF),
    primarySubtle: Color(0xFFFDF6E8),
    primaryDark: Color(0xFF80520F),
    progress: Color(0xFFA66C17),
    noticeBorder: Color(0xFFFCE2AE),
    scaffoldBg: Color(0xFFFBF6EB),
    surfaceWarm: Color(0xFFFAF3E6),
    borderLight: Color(0xFFF0E6D4),
    borderInput: Color(0xFFE4D7BE),
    darkScaffoldBg: Color(0xFF1B1914),
    darkSurface: Color(0xFF27241C),
    darkSurfaceWarm: Color(0xFF343027),
    darkBorder: Color(0xFF433E32),
    darkChipSelected: Color(0xFF584826),
  );

  static const sage = AppPalette._(
    primary: Color(0xFFA8CF9E),
    primaryLight: Color(0xFFD5E6C9),
    primarySubtle: Color(0xFFF0F7EA),
    primaryDark: Color(0xFF3F6B38),
    progress: Color(0xFF4F7D44),
    noticeBorder: Color(0xFFCFE5C8),
    scaffoldBg: Color(0xFFEEF5E7),
    surfaceWarm: Color(0xFFECF3E4),
    borderLight: Color(0xFFD9E6CF),
    borderInput: Color(0xFFC5D7BA),
    darkScaffoldBg: Color(0xFF171B16),
    darkSurface: Color(0xFF20261F),
    darkSurfaceWarm: Color(0xFF2C332A),
    darkBorder: Color(0xFF384136),
    darkChipSelected: Color(0xFF3A5235),
  );

  static const sky = AppPalette._(
    primary: Color(0xFF9CC7EC),
    primaryLight: Color(0xFFD5E4F5),
    primarySubtle: Color(0xFFF0F5FB),
    primaryDark: Color(0xFF2F5F8C),
    progress: Color(0xFF437AAC),
    noticeBorder: Color(0xFFC0DCF3),
    scaffoldBg: Color(0xFFF0F5FB),
    surfaceWarm: Color(0xFFEDF3FA),
    borderLight: Color(0xFFDEE5F0),
    borderInput: Color(0xFFCBD6E5),
    darkScaffoldBg: Color(0xFF15191D),
    darkSurface: Color(0xFF1F252B),
    darkSurfaceWarm: Color(0xFF2A323A),
    darkBorder: Color(0xFF37414A),
    darkChipSelected: Color(0xFF2F4C66),
  );

  final Color primary;
  final Color primaryLight;
  final Color primarySubtle;
  final Color primaryDark;

  /// Progress bars, focused inputs and the notice icon: the primary color is
  /// too pale to read on light surfaces.
  final Color progress;
  final Color noticeBorder;
  final Color scaffoldBg;
  final Color surfaceWarm;
  final Color borderLight;
  final Color borderInput;
  final Color darkScaffoldBg;
  final Color darkSurface;
  final Color darkSurfaceWarm;
  final Color darkBorder;
  final Color darkChipSelected;

  @override
  AppPalette copyWith() => this;

  /// Palettes are fixed sets, so a theme animation switches halfway.
  @override
  AppPalette lerp(AppPalette? other, double t) =>
      other == null || t < 0.5 ? this : other;
}
