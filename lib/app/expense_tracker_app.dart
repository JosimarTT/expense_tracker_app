import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';

import '../features/dashboard/presentation/dashboard_page.dart';
import 'theme/app_theme.dart';

const _monthFirst = Locale('en', 'US');
const _dayFirst = Locale('en', 'GB');

class ExpenseTrackerApp extends StatelessWidget {
  const ExpenseTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Expense Tracker',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [_monthFirst, _dayFirst],
      // The app is in English only; the device region sets the date order.
      localeListResolutionCallback: (locales, _) {
        final device = locales?.firstOrNull ?? _monthFirst;
        return device.countryCode == 'US' ||
                (device.countryCode == null && device.languageCode == 'en')
            ? _monthFirst
            : _dayFirst;
      },
      builder: (context, child) {
        // Every DateFormat without an explicit locale uses this default.
        Intl.defaultLocale = Localizations.localeOf(context).toString();
        return child!;
      },
      home: const DashboardPage(),
    );
  }
}
