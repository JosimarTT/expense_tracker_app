import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xFFFDC46A);
  static const primaryLight = Color(0xFFFEF0D5);
  static const primarySubtle = Color(0xFFFFF7E8);
  static const primaryDark = Color(0xFF8A5A14);

  /// Progress bars: honey is too pale to read against its track.
  static const progress = Color(0xFFB5761B);

  static const coral = Color(0xFFB8433F);
  static const coralLight = Color(0xFFFEECE8);
  static const coralForeground = Color(0xFFA03A37);
  static const currencyBadgeBackground = Color(0xFFFEECE8);
  static const currencyBadgeBorder = Color(0xFFFBD0C8);
  static const currencyBadgeForeground = Color(0xFFA03A37);
  static const securityNoticeBackground = Color(0xFFFFF7E8);
  static const securityNoticeBorder = Color(0xFFFCE2AE);
  static const securityNoticeForeground = Color(0xFFB5761B);
  static const mint = Color(0xFF2F7A4D);
  static const mintLight = Color(0xFFEDF4E6);
  static const mintForeground = Color(0xFF24653E);
  static const sky = Color(0xFF3A6EA5);
  static const skyLight = Color(0xFFE6F1F6);
  static const skyForeground = Color(0xFF2C5F93);
  static const lavender = Color(0xFFB590F8);
  static const lavenderLight = Color(0xFFF4EEFF);

  static const scaffoldBg = Color(0xFFFEFAF6);
  static const cardSurface = Color(0xFFFFFFFF);
  static const surfaceWarm = Color(0xFFFEF6EC);
  static const modalSurface = Color(0xFFFFFFFF);

  static const borderLight = Color(0xFFF4ECE2);
  static const borderInput = Color(0xFFEDE2D4);
  static const borderInputFocused = Color(0xFFB5761B);

  static const textHeadline = Color(0xFF332923);
  static const textBody = Color(0xFF4A3E36);
  static const textMuted = Color(0xFF766B64);
  static const textPlaceholder = Color(0xFF8A7F77);

  static const avatarNekoBg = Color(0xFFFFF1DF);
  static const avatarPiggyBg = Color(0xFFFFEAE7);
  static const avatarKumaBg = Color(0xFFF7ECE1);
  static const avatarBobaBg = Color(0xFFEFE9FC);

  /// The donut's grouped "Other" segment; textMuted is too heavy among pastels.
  static const chartOther = Color(0xFF9E9188);

  static const darkScaffoldBg = Color(0xFF1C1917);
  static const darkSurface = Color(0xFF292420);
  static const darkSurfaceWarm = Color(0xFF36302B);
  static const darkBorder = Color(0xFF423B35);
  static const darkTextPrimary = Color(0xFFFAF4EE);
  static const darkTextMuted = Color(0xFFA89E96);
  static const darkExpense = Color(0xFFFBAD98);
  static const darkIncome = Color(0xFFB1D7BF);
  static const darkInfo = Color(0xFFA0BEDF);
  static const darkChipSelected = Color(0xFF5A4526);
}

@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.income,
    required this.incomeContainer,
    required this.onIncomeContainer,
    required this.expense,
    required this.expenseContainer,
    required this.onExpenseContainer,
    required this.info,
    required this.infoContainer,
    required this.onInfoContainer,
  });

  static const light = AppSemanticColors(
    income: AppColors.mint,
    incomeContainer: AppColors.mintLight,
    onIncomeContainer: AppColors.mintForeground,
    expense: AppColors.coral,
    expenseContainer: AppColors.coralLight,
    onExpenseContainer: AppColors.coralForeground,
    info: AppColors.sky,
    infoContainer: AppColors.skyLight,
    onInfoContainer: AppColors.skyForeground,
  );

  static const dark = AppSemanticColors(
    income: AppColors.darkIncome,
    incomeContainer: AppColors.darkSurfaceWarm,
    onIncomeContainer: AppColors.darkIncome,
    expense: AppColors.darkExpense,
    expenseContainer: AppColors.darkSurfaceWarm,
    onExpenseContainer: AppColors.darkExpense,
    info: AppColors.darkInfo,
    infoContainer: AppColors.darkSurfaceWarm,
    onInfoContainer: AppColors.darkInfo,
  );

  final Color income;
  final Color incomeContainer;
  final Color onIncomeContainer;
  final Color expense;
  final Color expenseContainer;
  final Color onExpenseContainer;
  final Color info;
  final Color infoContainer;
  final Color onInfoContainer;

  @override
  AppSemanticColors copyWith({
    Color? income,
    Color? incomeContainer,
    Color? onIncomeContainer,
    Color? expense,
    Color? expenseContainer,
    Color? onExpenseContainer,
    Color? info,
    Color? infoContainer,
    Color? onInfoContainer,
  }) => AppSemanticColors(
    income: income ?? this.income,
    incomeContainer: incomeContainer ?? this.incomeContainer,
    onIncomeContainer: onIncomeContainer ?? this.onIncomeContainer,
    expense: expense ?? this.expense,
    expenseContainer: expenseContainer ?? this.expenseContainer,
    onExpenseContainer: onExpenseContainer ?? this.onExpenseContainer,
    info: info ?? this.info,
    infoContainer: infoContainer ?? this.infoContainer,
    onInfoContainer: onInfoContainer ?? this.onInfoContainer,
  );

  @override
  AppSemanticColors lerp(AppSemanticColors? other, double t) {
    if (other == null) return this;
    return AppSemanticColors(
      income: Color.lerp(income, other.income, t)!,
      incomeContainer: Color.lerp(incomeContainer, other.incomeContainer, t)!,
      onIncomeContainer: Color.lerp(
        onIncomeContainer,
        other.onIncomeContainer,
        t,
      )!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseContainer: Color.lerp(
        expenseContainer,
        other.expenseContainer,
        t,
      )!,
      onExpenseContainer: Color.lerp(
        onExpenseContainer,
        other.onExpenseContainer,
        t,
      )!,
      info: Color.lerp(info, other.info, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
      onInfoContainer: Color.lerp(onInfoContainer, other.onInfoContainer, t)!,
    );
  }
}
