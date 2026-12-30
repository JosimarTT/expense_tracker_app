import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_palette.dart';

abstract final class AppTheme {
  static final light = build(AppPalette.honey, Brightness.light);
  static final dark = build(AppPalette.honey, Brightness.dark);

  static ThemeData build(AppPalette palette, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final surface = isDark ? palette.darkSurface : AppColors.cardSurface;
    final warmSurface = isDark ? palette.darkSurfaceWarm : palette.surfaceWarm;
    final background = isDark ? palette.darkScaffoldBg : palette.scaffoldBg;
    final text = isDark ? AppColors.darkTextPrimary : AppColors.textHeadline;
    final secondaryText = isDark
        ? AppColors.darkTextMuted
        : AppColors.textMuted;
    final border = isDark ? palette.darkBorder : palette.borderLight;
    final accentText = isDark ? palette.primaryLight : AppColors.textBody;
    final semantic = isDark
        ? AppSemanticColors.dark(palette)
        : AppSemanticColors.light;
    final focus = isDark ? palette.primary : palette.progress;
    // Text and icons on the pastel dark-mode accents need to be dark.
    final onAccent = isDark ? AppColors.textHeadline : Colors.white;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: palette.primary,
          brightness: brightness,
        ).copyWith(
          primary: palette.primary,
          onPrimary: AppColors.textHeadline,
          primaryContainer: isDark
              ? palette.darkSurfaceWarm
              : palette.primaryLight,
          onPrimaryContainer: isDark ? AppColors.darkTextPrimary : text,
          secondary: semantic.expense,
          onSecondary: onAccent,
          secondaryContainer: isDark
              ? palette.darkSurfaceWarm
              : AppColors.coralLight,
          onSecondaryContainer: isDark ? AppColors.darkTextPrimary : text,
          tertiary: semantic.info,
          onTertiary: onAccent,
          tertiaryContainer: isDark
              ? palette.darkSurfaceWarm
              : AppColors.skyLight,
          onTertiaryContainer: isDark ? AppColors.darkTextPrimary : text,
          surface: surface,
          onSurface: text,
          onSurfaceVariant: secondaryText,
          surfaceDim: background,
          surfaceBright: warmSurface,
          surfaceContainerLowest: background,
          surfaceContainerLow: warmSurface,
          surfaceContainer: warmSurface,
          surfaceContainerHigh: warmSurface,
          surfaceContainerHighest: warmSurface,
          outline: isDark ? AppColors.darkTextMuted : palette.borderInput,
          outlineVariant: border,
          error: semantic.expense,
          onError: onAccent,
          errorContainer: isDark
              ? palette.darkSurfaceWarm
              : AppColors.coralLight,
          onErrorContainer: isDark ? AppColors.darkTextPrimary : text,
          inverseSurface: isDark
              ? AppColors.darkTextPrimary
              : AppColors.textHeadline,
          onInverseSurface: isDark
              ? AppColors.textHeadline
              : AppColors.darkTextPrimary,
          inversePrimary: isDark ? palette.primaryDark : palette.primary,
          surfaceTint: Colors.transparent,
        );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'Nunito',
      scaffoldBackgroundColor: background,
      extensions: [semantic, palette],
    );
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
    );
    final dialogShape = cardShape.copyWith(side: BorderSide(color: border));
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: BorderSide(
        color: isDark ? palette.darkBorder : palette.borderInput,
        width: isDark ? 1 : 1.2,
      ),
    );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineMedium: base.textTheme.headlineMedium?.copyWith(
          color: isDark ? AppColors.darkTextPrimary : AppColors.textHeadline,
          fontSize: 24,
          fontWeight: FontWeight.w800,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          color: isDark ? AppColors.darkTextPrimary : AppColors.textHeadline,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          color: isDark ? AppColors.darkTextPrimary : AppColors.textHeadline,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: base.textTheme.bodyLarge?.copyWith(
          color: isDark ? AppColors.darkTextPrimary : AppColors.textBody,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(
          color: secondaryText,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
      dividerColor: border,
      hintColor: isDark ? AppColors.darkTextMuted : AppColors.textPlaceholder,
      appBarTheme: AppBarThemeData(
        backgroundColor: background,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: cardShape,
        clipBehavior: Clip.antiAlias,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? surface : AppColors.modalSurface,
        shape: dialogShape,
        surfaceTintColor: Colors.transparent,
      ),
      // Floats in line with the cards; the colors stay Material's inverse ones.
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? surface : AppColors.modalSurface,
        modalBackgroundColor: isDark ? surface : AppColors.modalSurface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 54),
          shape: buttonShape,
          textStyle: const TextStyle(
            fontFamily: 'Nunito',
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation: 0,
          minimumSize: const Size(64, 54),
          shape: buttonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentText,
          minimumSize: const Size(48, 48),
          shape: buttonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accentText,
          minimumSize: const Size(48, 48),
          shape: buttonShape,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: warmSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: focus, width: 2),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
        hintStyle: TextStyle(
          color: isDark ? AppColors.darkTextMuted : AppColors.textPlaceholder,
        ),
        labelStyle: TextStyle(color: secondaryText),
        floatingLabelStyle: TextStyle(
          color: isDark ? palette.primary : palette.primaryDark,
        ),
      ),
      // No chip side: it would override the type pills' selected border.
      chipTheme: ChipThemeData(
        backgroundColor: warmSurface,
        selectedColor: isDark ? palette.darkChipSelected : palette.primaryLight,
        checkmarkColor: text,
        elevation: 0,
        pressElevation: 0,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.textHeadline
              : secondaryText,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? palette.primary
              : warmSurface,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: isDark ? palette.primary : palette.progress,
        linearTrackColor: isDark ? palette.darkBorder : palette.primaryLight,
      ),
    );
  }
}
