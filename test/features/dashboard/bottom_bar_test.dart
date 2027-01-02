import 'dart:io';

import 'package:expense_tracker_app/app/theme/app_palette.dart';
import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/features/dashboard/presentation/dashboard_bottom_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/finders.dart';

void main() {
  testWidgets('The selected icon is filled with the palette color', (
    tester,
  ) async {
    const honey = Color(0xFFFDC46A);
    for (final palette in [AppPalette.honey, AppPalette.sage, AppPalette.sky]) {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          key: ValueKey(palette),
          theme: AppTheme.build(palette, Brightness.light),
          home: Scaffold(
            bottomNavigationBar: DashboardBottomBar(
              selected: DashboardTab.home,
              onSelected: (_) {},
              onAdd: () {},
            ),
          ),
        ),
      );
      final loader =
          tester.widget<SvgPicture>(find.byType(SvgPicture).first).bytesLoader
              as SvgAssetLoader;
      Color mapped(Color color) =>
          loader.colorMapper!.substitute(null, 'path', 'fill', color);
      expect(mapped(honey), palette.primary);
      expect(mapped(Colors.white), Colors.white);
    }
    // The mapping only works while the artwork uses this exact fill.
    for (final tab in ['home', 'transactions', 'stats', 'settings']) {
      expect(
        File('assets/images/nav/${tab}_selected.svg').readAsStringSync(),
        contains('fill="#FDC46A"'),
      );
    }
  });

  testWidgets('Only the selected tab shows the filled artwork', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(
          bottomNavigationBar: DashboardBottomBar(
            selected: DashboardTab.stats,
            onSelected: (_) {},
            onAdd: () {},
          ),
        ),
      ),
    );
    final assets = tester
        .widgetList<SvgPicture>(find.byType(SvgPicture))
        .map((svg) => (svg.bytesLoader as SvgAssetLoader).assetName);
    expect(assets, [
      'assets/images/nav/home.svg',
      'assets/images/nav/transactions.svg',
      'assets/images/nav/stats_selected.svg',
      'assets/images/nav/settings.svg',
    ]);
    expect(
      tester.getSemantics(find.byKey(const ValueKey('dashboard-tab-2'))),
      isSemantics(isSelected: true),
    );
    semantics.dispose();
  });

  for (final (width, scale, labelled) in [
    (800.0, 1.0, true),
    (320.0, 2.0, false),
  ]) {
    testWidgets('Labels at $width / $scale fit or are all hidden', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final semantics = tester.ensureSemantics();
      var selected = DashboardTab.home;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            bottomNavigationBar: DashboardBottomBar(
              selected: DashboardTab.home,
              onSelected: (value) => selected = value,
              onAdd: () {},
            ),
          ),
        ),
      );
      for (final label in ['Home', 'Transactions', 'Stats', 'Settings']) {
        expect(find.text(label), labelled ? findsOneWidget : findsNothing);
        expect(findTooltip(label), labelled ? findsNothing : findsOneWidget);
        expect(find.bySemanticsLabel(RegExp(label)), findsOneWidget);
      }
      await tester.tap(find.byKey(const ValueKey('dashboard-tab-1')));
      expect(selected, DashboardTab.transactions);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }
}
