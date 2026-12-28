import 'package:expense_tracker_app/app/expense_tracker_app.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/app/theme/app_colors.dart';
import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final theme in [AppTheme.light, AppTheme.dark]) {
    final brightness = theme.brightness;

    test('$brightness uses the shared palette and component geometry', () {
      final isDark = brightness == Brightness.dark;
      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.primary, AppColors.primary);
      expect(
        theme.scaffoldBackgroundColor,
        isDark ? AppColors.darkScaffoldBg : AppColors.scaffoldBg,
      );
      expect(
        theme.colorScheme.surface,
        isDark ? AppColors.darkSurface : AppColors.cardSurface,
      );
      expect(theme.textTheme.bodyLarge?.fontFamily, 'Nunito');
      expect(theme.textTheme.headlineMedium?.fontWeight, FontWeight.w800);
      expect(
        theme.cardTheme.shape,
        isA<RoundedRectangleBorder>().having(
          (shape) => shape.borderRadius,
          'borderRadius',
          BorderRadius.circular(24),
        ),
      );
      expect(
        theme.bottomSheetTheme.shape,
        const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      );
      expect(
        theme.filledButtonTheme.style?.minimumSize?.resolve({}),
        const Size(64, 54),
      );
      expect(
        theme.inputDecorationTheme.enabledBorder,
        isA<OutlineInputBorder>().having(
          (border) => border.borderRadius,
          'borderRadius',
          BorderRadius.circular(20),
        ),
      );
    });

    test('$brightness follows the exact Stitch palette tokens', () {
      final isDark = brightness == Brightness.dark;
      final scheme = theme.colorScheme;
      final semantic = theme.extension<AppSemanticColors>()!;
      expect(scheme.primary, AppColors.primary);
      expect(scheme.onPrimary, AppColors.textHeadline);
      expect(
        scheme.primaryContainer,
        isDark ? AppColors.darkSurfaceWarm : AppColors.primaryLight,
      );
      final income = isDark ? AppColors.darkIncome : AppColors.mint;
      final expense = isDark ? AppColors.darkExpense : AppColors.coral;
      final info = isDark ? AppColors.darkInfo : AppColors.sky;
      expect(scheme.secondary, expense);
      expect(scheme.tertiary, info);
      expect(scheme.error, expense);
      expect(semantic.income, income);
      expect(
        semantic.incomeContainer,
        isDark ? AppColors.darkSurfaceWarm : AppColors.mintLight,
      );
      expect(semantic.expense, expense);
      expect(
        semantic.onIncomeContainer,
        isDark ? income : AppColors.mintForeground,
      );
      expect(
        semantic.onExpenseContainer,
        isDark ? expense : AppColors.coralForeground,
      );
      expect(
        semantic.expenseContainer,
        isDark ? AppColors.darkSurfaceWarm : AppColors.coralLight,
      );
      expect(semantic.info, info);
      expect(
        semantic.infoContainer,
        isDark ? AppColors.darkSurfaceWarm : AppColors.skyLight,
      );
      expect(
        theme.inputDecorationTheme.fillColor,
        isDark ? AppColors.darkSurfaceWarm : AppColors.surfaceWarm,
      );
      expect(
        theme.inputDecorationTheme.hintStyle!.color,
        isDark ? AppColors.darkTextMuted : AppColors.textPlaceholder,
      );
      final border =
          theme.inputDecorationTheme.enabledBorder! as OutlineInputBorder;
      final focus =
          theme.inputDecorationTheme.focusedBorder! as OutlineInputBorder;
      expect(
        border.borderSide.color,
        isDark ? AppColors.darkBorder : AppColors.borderInput,
      );
      expect(
        focus.borderSide.color,
        isDark ? AppColors.primary : AppColors.borderInputFocused,
      );
      expect(focus.borderSide.width, 2);
    });

    test('$brightness text colors are readable on their surfaces', () {
      final scheme = theme.colorScheme;
      final semantic = theme.extension<AppSemanticColors>()!;
      final card = scheme.surface;
      final warm = scheme.surfaceContainerLow;
      final background = theme.scaffoldBackgroundColor;
      for (final (foreground, surface) in [
        (scheme.onPrimary, scheme.primary),
        (scheme.onSurfaceVariant, card),
        (scheme.onSurfaceVariant, warm),
        (scheme.onSurfaceVariant, background),
        (scheme.onError, scheme.error),
        (semantic.income, card),
        (semantic.expense, card),
        (semantic.info, card),
        (semantic.onIncomeContainer, semantic.incomeContainer),
        (semantic.onExpenseContainer, semantic.expenseContainer),
        (semantic.onInfoContainer, semantic.infoContainer),
        (theme.inputDecorationTheme.floatingLabelStyle!.color!, card),
      ]) {
        expect(
          _contrast(foreground, surface),
          greaterThanOrEqualTo(4.5),
          reason: '$foreground on $surface',
        );
      }
      final progress = theme.progressIndicatorTheme;
      expect(
        _contrast(progress.color!, progress.linearTrackColor!),
        greaterThanOrEqualTo(3),
      );
    });

    testWidgets(
      '$brightness follows system preference and keeps creation usable',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              profilesProvider.overrideWith((ref) => Stream.value([])),
            ],
            child: const ExpenseTrackerApp(),
          ),
        );
        await tester.pumpAndSettle();
        final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(app.themeMode, ThemeMode.system);
        expect(
          Theme.of(tester.element(find.byType(Scaffold))).brightness,
          brightness,
        );
        await tester.ensureVisible(find.text('Create your first profile'));
        await tester.tap(find.text('Create your first profile'));
        await tester.pumpAndSettle();
        expect(find.text('Create local profile'), findsOneWidget);
        await tester.ensureVisible(find.text('Create'));
        await tester.tap(find.text('Create'));
        await tester.pumpAndSettle();
        expect(find.text('Enter a profile name.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  test('palette tokens match the Stitch color schema exactly', () {
    expect(AppColors.primary, const Color(0xFFFDC46A));
    expect(AppColors.primaryLight, const Color(0xFFFEF0D5));
    expect(AppColors.primarySubtle, const Color(0xFFFFF7E8));
    expect(AppColors.primaryDark, const Color(0xFF8A5A14));
    expect(AppColors.coral, const Color(0xFFB8433F));
    expect(AppColors.coralLight, const Color(0xFFFEECE8));
    expect(AppColors.coralForeground, const Color(0xFFA03A37));
    expect(AppColors.mint, const Color(0xFF2F7A4D));
    expect(AppColors.mintLight, const Color(0xFFEDF4E6));
    expect(AppColors.mintForeground, const Color(0xFF24653E));
    expect(AppColors.sky, const Color(0xFF3A6EA5));
    expect(AppColors.skyLight, const Color(0xFFE6F1F6));
    expect(AppColors.lavender, const Color(0xFFB590F8));
    expect(AppColors.lavenderLight, const Color(0xFFF4EEFF));
    expect(AppColors.scaffoldBg, const Color(0xFFFEFAF6));
    expect(AppColors.cardSurface, Colors.white);
    expect(AppColors.surfaceWarm, const Color(0xFFFEF6EC));
    expect(AppColors.modalSurface, Colors.white);
    expect(AppColors.borderLight, const Color(0xFFF4ECE2));
    expect(AppColors.borderInput, const Color(0xFFEDE2D4));
    expect(AppColors.borderInputFocused, const Color(0xFFB5761B));
    expect(AppColors.textHeadline, const Color(0xFF332923));
    expect(AppColors.textBody, const Color(0xFF4A3E36));
    expect(AppColors.textMuted, const Color(0xFF766B64));
    expect(AppColors.textPlaceholder, const Color(0xFF8A7F77));
    expect(AppColors.avatarNekoBg, const Color(0xFFFFF1DF));
    expect(AppColors.avatarPiggyBg, const Color(0xFFFFEAE7));
    expect(AppColors.avatarKumaBg, const Color(0xFFF7ECE1));
    expect(AppColors.avatarBobaBg, const Color(0xFFEFE9FC));
    expect(AppColors.darkScaffoldBg, const Color(0xFF1C1917));
    expect(AppColors.darkSurface, const Color(0xFF292420));
    expect(AppColors.darkSurfaceWarm, const Color(0xFF36302B));
    expect(AppColors.darkBorder, const Color(0xFF423B35));
    expect(AppColors.darkTextPrimary, const Color(0xFFFAF4EE));
    expect(AppColors.darkTextMuted, const Color(0xFFA89E96));
  });

  test('semantic theme extension supports copy and animation', () {
    const light = AppSemanticColors.light;
    const dark = AppSemanticColors.dark;
    expect(light.copyWith().income, light.income);
    expect(light.copyWith(info: Colors.purple).info, Colors.purple);
    expect(light.copyWith().onIncomeContainer, light.onIncomeContainer);
    expect(
      light.copyWith(onExpenseContainer: Colors.red).onExpenseContainer,
      Colors.red,
    );
    expect(
      light.copyWith(onIncomeContainer: Colors.green).onIncomeContainer,
      Colors.green,
    );
    for (final t in [0.0, 0.5, 1.0]) {
      expect(
        light.lerp(dark, t).onIncomeContainer,
        Color.lerp(light.onIncomeContainer, dark.onIncomeContainer, t),
      );
      expect(
        light.lerp(dark, t).onExpenseContainer,
        Color.lerp(light.onExpenseContainer, dark.onExpenseContainer, t),
      );
    }
    expect(light.lerp(null, 0.5), same(light));
    expect(light.lerp(dark, 0).expense, light.expense);
    expect(light.lerp(dark, 1).infoContainer, dark.infoContainer);
    expect(
      light.lerp(dark, 0.5).income,
      Color.lerp(light.income, dark.income, 0.5),
    );
  });

  test('bundled Nunito font is a valid TrueType asset', () async {
    final data = await rootBundle.load('assets/fonts/Nunito-Variable.ttf');
    expect(data.getUint32(0), 0x00010000);
    final loader = FontLoader('Nunito')..addFont(Future.value(data));
    await loader.load();
  });
}

double _contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
}
