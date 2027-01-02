import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/l10n/l10n.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/settings/domain/settings_repository.dart';
import 'providers.dart';
import 'theme/app_palette.dart';
import 'theme/app_theme.dart';

const _monthFirst = Locale('en', 'US');
const _dayFirst = Locale('en', 'GB');
const _spanish = Locale('es');

class ExpenseTrackerApp extends ConsumerWidget {
  const ExpenseTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeChoiceProvider).value ?? ThemeChoice.system;
    final palette = AppPalette.of(
      ref.watch(paletteChoiceProvider).value ?? PaletteChoice.sky,
    );
    final language =
        ref.watch(languageChoiceProvider).value ?? LanguageChoice.system;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Llamita',
      theme: AppTheme.build(palette, Brightness.light),
      darkTheme: AppTheme.build(palette, Brightness.dark),
      themeMode: switch (theme) {
        ThemeChoice.system => ThemeMode.system,
        ThemeChoice.light => ThemeMode.light,
        ThemeChoice.dark => ThemeMode.dark,
      },
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: const [_monthFirst, _dayFirst, _spanish],
      // A chosen language keeps the phone's region, which sets the date order.
      locale: language.code == null
          ? null
          : Locale(
              language.code!,
              WidgetsBinding.instance.platformDispatcher.locale.countryCode,
            ),
      // The first of the phone's languages that the app speaks, else English.
      localeListResolutionCallback: (locales, _) {
        final device = locales?.firstOrNull ?? _monthFirst;
        final spoken = locales
            ?.map((locale) => locale.languageCode)
            .where((code) => code == 'en' || code == 'es')
            .firstOrNull;
        if (spoken == 'es') return _spanish;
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
