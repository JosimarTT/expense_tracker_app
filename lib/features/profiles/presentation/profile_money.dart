import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/money/minor_units.dart';
import '../../../core/money/money_format.dart';
import '../../../core/widgets/device_locale.dart';
import '../domain/profile.dart';

/// [minor] units in the profile's currency.
String formatProfileMoney(
  BuildContext context,
  LocalProfile profile,
  int minor,
) => formatMoney(
  minor,
  profile.currencyCode,
  profile.currencyScale,
  locale: deviceLocale(context),
);

/// [formatProfileMoney] for an exact total, which may exceed the range.
String formatProfileTotal(
  BuildContext context,
  LocalProfile profile,
  BigInt minor,
) => minor.abs() > maxMinorUnitsBig
    ? context.l10n.totalOutOfRange
    : formatProfileMoney(context, profile, minor.toInt());
