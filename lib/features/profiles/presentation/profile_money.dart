import 'package:material_ui/material_ui.dart';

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
