import 'dart:io';

import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/features/profiles/domain/category_options.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_avatar.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_editor_dialog.dart';
import 'package:expense_tracker_app/features/profiles/presentation/profile_avatar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

const profile = LocalProfile(
  id: 'a',
  name: 'Personal',
  currencyCode: 'USD',
  currencyScale: 2,
);

void main() {
  testWidgets(
    'Category picker and name field share the selected icon and color',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: CategoryEditorDialog(profile: profile)),
          ),
        ),
      );
      final iconOption = find.byKey(
        const ValueKey('category-icon-subscriptions'),
      );
      await tester.ensureVisible(iconOption);
      await tester.tap(iconOption);
      await tester.pumpAndSettle();
      final color = CategoryOptions.colors[1];
      final colorOption = find.byKey(ValueKey('category-color-$color'));
      await tester.ensureVisible(colorOption);
      await tester.tap(colorOption);
      await tester.pumpAndSettle();
      final avatars = tester
          .widgetList<CategoryAvatar>(find.byType(CategoryAvatar))
          .toList();
      expect(avatars, hasLength(CategoryOptions.iconKeys.length + 1));
      expect(avatars.every((avatar) => avatar.colorArgb == color), isTrue);
      final fieldAvatar = tester.widget<CategoryAvatar>(
        find.descendant(
          of: find.byType(TextField),
          matching: find.byType(CategoryAvatar),
        ),
      );
      expect(fieldAvatar.iconKey, 'subscriptions');
    },
  );

  testWidgets('Every icon key and avatar has bundled artwork that renders', (
    tester,
  ) async {
    final assets = [
      for (final key in CategoryOptions.iconKeys) categoryIconAsset(key),
      for (final avatar in ProfileAvatar.values) avatar.asset,
      for (final tab in ['home', 'transactions', 'stats', 'settings']) ...[
        'assets/images/nav/$tab.svg',
        'assets/images/nav/${tab}_selected.svg',
      ],
      for (final scene in ['welcome', 'piggy_bank'])
        'assets/images/mascot/$scene.svg',
    ];
    expect(assets.toSet(), hasLength(assets.length));
    for (final asset in assets) {
      expect(File(asset).existsSync(), isTrue, reason: asset);
      await tester.pumpWidget(MaterialApp(home: SvgPicture.asset(asset)));
      await tester.runAsync(() => SvgAssetLoader(asset).loadBytes(null));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: asset);
    }
  });

  test('Avatars and mascots use the soft outline and flat fills', () {
    final assets = [
      for (final avatar in ProfileAvatar.values) avatar.asset,
      for (final scene in ['welcome', 'piggy_bank'])
        'assets/images/mascot/$scene.svg',
    ];
    for (final asset in assets) {
      final svg = File(asset).readAsStringSync();
      expect(svg, contains('stroke="#8C6A58"'), reason: asset);
      expect(
        svg,
        isNot(contains('stroke="#4A3E36" stroke-width="2.')),
        reason: asset,
      );
      expect(
        svg,
        isNot(matches(RegExp('Gradient|<filter|<style'))),
        reason: asset,
      );
    }
  });

  test('Category artwork uses the artwork colors with a darker shade', () {
    // Each fill and its shade, as listed in the design document.
    const shades = {
      '#F47C68': '#DB5F4C',
      '#6FA3E0': '#4F86C9',
      '#7CC686': '#5CAA69',
      '#FACF57': '#E6B236',
      '#FFB23E': '#E8952A',
      '#F9A352': '#E38636',
      '#C8996B': '#AC7D50',
      '#BC90E3': '#A073CC',
      '#EC85B0': '#D66897',
      '#5FC2BC': '#42A59F',
      '#B5DCF5': '#90C2E6',
      '#FFF6EA': '#F0DEC6',
    };
    const plain = {'#4A3E36', '#FFFFFF'};
    for (final key in CategoryOptions.iconKeys) {
      final asset = categoryIconAsset(key);
      final colors = RegExp('#[0-9A-F]{6}')
          .allMatches(File(asset).readAsStringSync())
          .map((match) => match[0]!)
          .toSet();
      expect(
        colors.difference({...shades.keys, ...shades.values, ...plain}),
        isEmpty,
        reason: asset,
      );
      expect(
        shades.entries.any(
          (entry) => colors.contains(entry.key) && colors.contains(entry.value),
        ),
        isTrue,
        reason: '$asset has no shade',
      );
    }
  });

  testWidgets('A category tile is tinted with its color', (tester) async {
    for (final key in ['home', 'unknown']) {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: CategoryAvatar(iconKey: key, colorArgb: 0xFF93B7E0),
          ),
        ),
      );
      final tile = tester.widget<Container>(find.byType(Container));
      expect(
        (tile.decoration! as BoxDecoration).color,
        CategoryAvatar.tint(0xFF93B7E0),
      );
      expect(
        tester.widget<CategoryIcon>(find.byType(CategoryIcon)).iconKey,
        key,
      );
      expect(tester.getSize(find.byType(CategoryAvatar)), const Size(40, 40));
    }
    expect(categoryIconAsset('unknown'), categoryIconAsset('category'));
  });

  testWidgets('A category tile is white on a tinted row', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: CategoryAvatar(
            iconKey: 'home',
            colorArgb: 0xFF93B7E0,
            onTintedRow: true,
          ),
        ),
      ),
    );
    final tile = tester.widget<Container>(find.byType(Container));
    expect((tile.decoration! as BoxDecoration).color, Colors.white);
  });
}
