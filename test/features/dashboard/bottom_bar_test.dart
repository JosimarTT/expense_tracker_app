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
}
