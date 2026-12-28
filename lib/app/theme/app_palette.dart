import 'package:flutter/material.dart';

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
    primaryLight: Color(0xFFFFE2A8),
    primarySubtle: Color(0xFFFFF6E0),
    primaryDark: Color(0xFF80520F),
    progress: Color(0xFFA3670F),
    noticeBorder: Color(0xFFFCE2AE),
    scaffoldBg: Color(0xFFFFF3DA),
    surfaceWarm: Color(0xFFFFF0D2),
    borderLight: Color(0xFFF5E2BD),
    borderInput: Color(0xFFEBD3A3),
    darkScaffoldBg: Color(0xFF1A160C),
    darkSurface: Color(0xFF272113),
    darkSurfaceWarm: Color(0xFF352D1B),
    darkBorder: Color(0xFF4A3F26),
    darkChipSelected: Color(0xFF66491A),
  );

  static const sage = AppPalette._(
    primary: Color(0xFFA8CF9E),
    primaryLight: Color(0xFFE3F0DE),
    primarySubtle: Color(0xFFF1F8EE),
    primaryDark: Color(0xFF3F6B38),
    progress: Color(0xFF5B8A52),
    noticeBorder: Color(0xFFCFE5C8),
    scaffoldBg: Color(0xFFF8FBF6),
    surfaceWarm: Color(0xFFF0F6ED),
    borderLight: Color(0xFFE4EDE0),
    borderInput: Color(0xFFD6E3D1),
    darkScaffoldBg: Color(0xFF171B16),
    darkSurface: Color(0xFF20261F),
    darkSurfaceWarm: Color(0xFF2C332A),
    darkBorder: Color(0xFF384136),
    darkChipSelected: Color(0xFF3A5235),
  );

  static const sky = AppPalette._(
    primary: Color(0xFF9CC7EC),
    primaryLight: Color(0xFFDDECF9),
    primarySubtle: Color(0xFFEFF6FC),
    primaryDark: Color(0xFF2F5F8C),
    progress: Color(0xFF4A83B8),
    noticeBorder: Color(0xFFC0DCF3),
    scaffoldBg: Color(0xFFF6FAFD),
    surfaceWarm: Color(0xFFEDF4FA),
    borderLight: Color(0xFFE0EAF2),
    borderInput: Color(0xFFD0DEEA),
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
