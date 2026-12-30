import 'package:expense_tracker_app/app/expense_tracker_app.dart';
import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/app/theme/app_colors.dart';
import 'package:expense_tracker_app/app/theme/app_palette.dart';
import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/features/profiles/domain/category_options.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_avatar.dart';
import 'package:expense_tracker_app/features/settings/domain/settings_repository.dart';
import 'package:expense_tracker_app/features/transactions/domain/financial_transaction.dart';
import 'package:expense_tracker_app/features/transactions/presentation/transaction_type_icon.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (choice, brightness) in [
    for (final choice in PaletteChoice.values)
      for (final brightness in Brightness.values) (choice, brightness),
  ]) {
    final palette = AppPalette.of(choice);
    final theme = AppTheme.build(palette, brightness);
    final name = '${choice.name} $brightness';

    test('$name uses the shared palette and component geometry', () {
      final isDark = brightness == Brightness.dark;
      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.primary, palette.primary);
      expect(
        theme.scaffoldBackgroundColor,
        isDark ? palette.darkScaffoldBg : palette.scaffoldBg,
      );
      expect(
        theme.colorScheme.surface,
        isDark ? palette.darkSurface : AppColors.cardSurface,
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
      // Cards have no outline; dialogs keep theirs.
      expect(
        (theme.cardTheme.shape! as RoundedRectangleBorder).side,
        BorderSide.none,
      );
      expect(
        (theme.dialogTheme.shape! as RoundedRectangleBorder).side.color,
        theme.colorScheme.outlineVariant,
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

    test('$name gives every action button the same corners', () {
      for (final style in [
        theme.filledButtonTheme.style,
        theme.elevatedButtonTheme.style,
        theme.outlinedButtonTheme.style,
        theme.textButtonTheme.style,
      ]) {
        expect(
          style?.shape?.resolve({}),
          isA<RoundedRectangleBorder>().having(
            (shape) => shape.borderRadius,
            'borderRadius',
            BorderRadius.circular(16),
          ),
        );
      }
    });

    test('$name rounds action menus', () {
      expect(
        theme.popupMenuTheme.shape,
        isA<RoundedRectangleBorder>().having(
          (shape) => shape.borderRadius,
          'borderRadius',
          BorderRadius.circular(20),
        ),
      );
    });

    test('$name floats rounded snackbars in line with the cards', () {
      final snackBar = theme.snackBarTheme;
      expect(snackBar.behavior, SnackBarBehavior.floating);
      expect(snackBar.insetPadding, const EdgeInsets.fromLTRB(16, 0, 16, 8));
      expect(snackBar.elevation, 0);
      expect(
        snackBar.shape,
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      );
    });

    test('$name follows the exact Stitch palette tokens', () {
      final isDark = brightness == Brightness.dark;
      final scheme = theme.colorScheme;
      final semantic = theme.extension<AppSemanticColors>()!;
      expect(scheme.primary, palette.primary);
      expect(scheme.onPrimary, AppColors.textHeadline);
      expect(
        scheme.primaryContainer,
        isDark ? palette.darkSurfaceWarm : palette.primaryLight,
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
        isDark ? palette.darkSurfaceWarm : AppColors.mintLight,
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
        isDark ? palette.darkSurfaceWarm : AppColors.coralLight,
      );
      expect(semantic.info, info);
      expect(
        semantic.infoContainer,
        isDark ? palette.darkSurfaceWarm : AppColors.skyLight,
      );
      expect(
        theme.inputDecorationTheme.fillColor,
        isDark ? palette.darkSurfaceWarm : palette.surfaceWarm,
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
        isDark ? palette.darkBorder : palette.borderInput,
      );
      expect(
        focus.borderSide.color,
        isDark ? palette.primary : palette.progress,
      );
      expect(focus.borderSide.width, 2);
    });

    test('$name text colors are readable on their surfaces', () {
      final scheme = theme.colorScheme;
      final semantic = theme.extension<AppSemanticColors>()!;
      final card = scheme.surface;
      final warm = scheme.surfaceContainerLow;
      final background = theme.scaffoldBackgroundColor;
      for (final (foreground, surface) in [
        (scheme.onPrimary, scheme.primary),
        (scheme.onSurface, theme.chipTheme.selectedColor!),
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

    test('$name category rows stand out from the page and are readable', () {
      final semantic = theme.extension<AppSemanticColors>()!;
      final page = theme.scaffoldBackgroundColor;
      for (final color in CategoryOptions.colors) {
        final row = CategoryAvatar.rowTint(theme.colorScheme, color);
        final reason = 'category ${Color(color)}';
        expect(
          _difference(page, row),
          greaterThanOrEqualTo(15),
          reason: reason,
        );
        expect(
          _difference(row, CategoryAvatar.tint(color)),
          greaterThanOrEqualTo(40),
          reason: 'tile on $reason',
        );
        // The artwork's outline.
        expect(
          _contrast(const Color(0xFF4A3E36), CategoryAvatar.tint(color)),
          greaterThanOrEqualTo(4.5),
          reason: 'outline on $reason',
        );
        for (final text in [
          theme.colorScheme.onSurface,
          theme.textTheme.bodyLarge!.color!,
          for (final type in TransactionType.values)
            type.foregroundColor(semantic),
        ]) {
          expect(
            _contrast(text, row),
            greaterThanOrEqualTo(4.5),
            reason: '$text on $reason',
          );
        }
      }
    });
  }

  for (final brightness in Brightness.values) {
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

  test('light backgrounds stay distinct from the summary tiles', () {
    for (final choice in PaletteChoice.values) {
      final page = AppPalette.of(choice).scaffoldBg;
      for (final tile in [
        AppColors.coralLight,
        AppColors.mintLight,
        AppColors.skyLight,
      ]) {
        expect(
          _difference(page, tile),
          greaterThanOrEqualTo(15),
          reason: '${choice.name} page $page and tile $tile',
        );
      }
    }
  });

  test('palette tokens match the design system exactly', () {
    for (final (palette, tokens) in [
      (
        AppPalette.honey,
        [
          0xFFFDC46A,
          0xFFFAE6BF,
          0xFFFDF6E8,
          0xFF80520F,
          0xFFA66C17,
          0xFFFCE2AE,
          0xFFFBF6EB,
          0xFFFAF3E6,
          0xFFF0E6D4,
          0xFFE4D7BE,
          0xFF1B1914,
          0xFF27241C,
          0xFF343027,
          0xFF433E32,
          0xFF584826,
        ],
      ),
      (
        AppPalette.sage,
        [
          0xFFA8CF9E,
          0xFFD5E6C9,
          0xFFF0F7EA,
          0xFF3F6B38,
          0xFF4F7D44,
          0xFFCFE5C8,
          0xFFEEF5E7,
          0xFFECF3E4,
          0xFFD9E6CF,
          0xFFC5D7BA,
          0xFF171B16,
          0xFF20261F,
          0xFF2C332A,
          0xFF384136,
          0xFF3A5235,
        ],
      ),
      (
        AppPalette.sky,
        [
          0xFF9CC7EC,
          0xFFD5E4F5,
          0xFFF0F5FB,
          0xFF2F5F8C,
          0xFF437AAC,
          0xFFC0DCF3,
          0xFFF0F5FB,
          0xFFEDF3FA,
          0xFFDEE5F0,
          0xFFCBD6E5,
          0xFF15191D,
          0xFF1F252B,
          0xFF2A323A,
          0xFF37414A,
          0xFF2F4C66,
        ],
      ),
    ]) {
      expect([
        palette.primary,
        palette.primaryLight,
        palette.primarySubtle,
        palette.primaryDark,
        palette.progress,
        palette.noticeBorder,
        palette.scaffoldBg,
        palette.surfaceWarm,
        palette.borderLight,
        palette.borderInput,
        palette.darkScaffoldBg,
        palette.darkSurface,
        palette.darkSurfaceWarm,
        palette.darkBorder,
        palette.darkChipSelected,
      ], tokens.map(Color.new));
    }
  });

  test('shared tokens match the design system exactly', () {
    expect(AppColors.coral, const Color(0xFFB8433F));
    expect(AppColors.coralLight, const Color(0xFFFEECE8));
    expect(AppColors.coralForeground, const Color(0xFFA03A37));
    expect(AppColors.mint, const Color(0xFF2F7A4D));
    expect(AppColors.mintLight, const Color(0xFFE0EFD5));
    expect(AppColors.mintForeground, const Color(0xFF24653E));
    expect(AppColors.sky, const Color(0xFF3A6EA5));
    expect(AppColors.skyLight, const Color(0xFFD9E9F5));
    expect(AppColors.lavender, const Color(0xFFB590F8));
    expect(AppColors.lavenderLight, const Color(0xFFF4EEFF));
    expect(AppColors.cardSurface, Colors.white);
    expect(AppColors.modalSurface, Colors.white);
    expect(AppColors.textHeadline, const Color(0xFF332923));
    expect(AppColors.textBody, const Color(0xFF4A3E36));
    expect(AppColors.textMuted, const Color(0xFF766B64));
    expect(AppColors.textPlaceholder, const Color(0xFF8A7F77));
    expect(AppColors.avatarNekoBg, const Color(0xFFFFF1DF));
    expect(AppColors.avatarPiggyBg, const Color(0xFFFFEAE7));
    expect(AppColors.avatarKumaBg, const Color(0xFFF7ECE1));
    expect(AppColors.avatarBobaBg, const Color(0xFFEFE9FC));
    expect(AppColors.darkTextPrimary, const Color(0xFFFAF4EE));
    expect(AppColors.darkTextMuted, const Color(0xFFA89E96));
  });

  test('semantic theme extension supports copy and animation', () {
    const light = AppSemanticColors.light;
    final dark = AppSemanticColors.dark(AppPalette.honey);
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

/// The sum of the channel differences, each from 0 to 255.
double _difference(Color a, Color b) =>
    ((a.r - b.r).abs() + (a.g - b.g).abs() + (a.b - b.b).abs()) * 255;

double _contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
}
