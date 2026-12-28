import 'package:expense_tracker_app/features/dashboard/presentation/dashboard_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Only the selected tab shows the filled artwork', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: DashboardBottomBar(
            selected: 2,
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
      'assets/images/nav/profile.svg',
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
      var selected = 0;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            bottomNavigationBar: DashboardBottomBar(
              selected: 0,
              onSelected: (value) => selected = value,
              onAdd: () {},
            ),
          ),
        ),
      );
      for (final label in ['Home', 'Transactions', 'Stats', 'Profile']) {
        expect(find.text(label), labelled ? findsOneWidget : findsNothing);
        expect(find.byTooltip(label), labelled ? findsNothing : findsOneWidget);
        expect(find.bySemanticsLabel(RegExp(label)), findsOneWidget);
      }
      await tester.tap(find.byKey(const ValueKey('dashboard-tab-1')));
      expect(selected, 1);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }
}
