import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money_format.dart';
import '../../../core/widgets/device_locale.dart';

// Simple currency symbols don't vary by locale, and intl throws for some.
String _currencySymbol(String code) =>
    NumberFormat.simpleCurrency(locale: 'en_US', name: code).currencySymbol;

/// A sample amount as the profile will show it: five whole digits, enough for
/// grouping, and every decimal place of [currency].
String currencyExample(BuildContext context, Currency currency) => formatMoney(
  int.parse('123456789'.substring(0, 5 + currency.scale)),
  currency.code,
  currency.scale,
  locale: deviceLocale(context),
);

class CurrencyBadge extends StatelessWidget {
  const CurrencyBadge({required this.code, super.key});

  final String code;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: 48,
        height: 48,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            _currencySymbol(code),
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontSize: 24, color: colors.onSurface),
          ),
        ),
      ),
    );
  }
}

class PopularCurrencyChips extends StatelessWidget {
  const PopularCurrencyChips({
    required this.selectedCode,
    required this.onSelected,
    super.key,
  });

  final String selectedCode;
  final ValueChanged<String>? onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final code in ['USD', 'EUR', 'JPY', 'GBP', 'BRL'])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Tooltip(
                message: context.l10n.currencyName(code),
                child: ChoiceChip(
                  key: ValueKey('quick-currency-$code'),
                  showCheckmark: false,
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _currencySymbol(code),
                        style: TextStyle(
                          color: code == selectedCode
                              ? theme.colorScheme.onPrimary
                              : (isDark
                                    ? AppColors.darkTextMuted
                                    : AppColors.textMuted),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(code),
                      if (code == selectedCode) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.check,
                          size: 14,
                          color: theme.colorScheme.onPrimary,
                        ),
                      ],
                    ],
                  ),
                  selected: code == selectedCode,
                  selectedColor: theme.colorScheme.primary,
                  backgroundColor: theme.colorScheme.surfaceContainerLow,
                  elevation: 0,
                  pressElevation: 0,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: code == selectedCode
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outlineVariant,
                      width: code == selectedCode ? 1.5 : 1,
                    ),
                  ),
                  labelStyle: TextStyle(
                    color: code == selectedCode
                        ? theme.colorScheme.onPrimary
                        : (isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textBody),
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: onSelected == null
                      ? null
                      : (_) => onSelected!(code),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
