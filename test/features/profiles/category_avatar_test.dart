import 'dart:io';

import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/core/widgets/mascot_image.dart';
import 'package:expense_tracker_app/features/profiles/domain/category_options.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_avatar.dart';
import 'package:expense_tracker_app/features/profiles/presentation/category_editor_dialog.dart';
import 'package:expense_tracker_app/features/profiles/presentation/profile_avatar.dart';
import 'package:flutter/services.dart';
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

/// Tall enough to show the icon window under the form's fields.
void tallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets(
    'Category picker and name field share the selected icon and color',
    (tester) async {
      tallView(tester);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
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

  test('A hundred icons, each in one group and none without artwork', () {
    final keys = [
      for (final group in CategoryOptions.iconGroups.values) ...group,
    ];
    expect(keys, hasLength(100));
    expect(keys.toSet(), hasLength(100));
    // Stored in existing data, so these may never be renamed or removed.
    expect(
      keys,
      containsAll([
        'category',
        'payments',
        'home',
        'grocery',
        'directions_car',
        'restaurant',
        'movie',
        'health_and_safety',
        'school',
        'shopping_bag',
        'pets',
        'flight',
        'bolt',
        'subscriptions',
        'fitness_center',
        'work',
      ]),
    );
    final files = [
      for (final file in Directory('assets/images/categories').listSync())
        file.uri.pathSegments.last,
    ];
    expect(files.toSet(), {for (final key in keys) '$key.svg'});
  });

  testWidgets('Icons are grouped and one of the last group can be chosen', (
    tester,
  ) async {
    tallView(tester);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          theme: AppTheme.light,
          home: const Scaffold(body: CategoryEditorDialog(profile: profile)),
        ),
      ),
    );
    final en = lookupAppLocalizations(const Locale('en'));
    for (final group in CategoryOptions.iconGroups.keys) {
      expect(find.text(en.iconGroup(group)), findsOneWidget);
    }
    expect(
      tester.getRect(find.text('Color')).top,
      lessThan(tester.getRect(find.text('Icon')).top),
    );
    final option = find.byKey(const ValueKey('category-icon-insurance'));
    await tester.ensureVisible(option);
    // The default tile size, as in lists, in a button that stays 48px.
    expect(
      tester.getSize(
        find.descendant(of: option, matching: find.byType(CategoryAvatar)),
      ),
      const Size(40, 40),
    );
    expect(tester.getSize(option), const Size(48, 48));
    await tester.tap(option);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(option), isSemantics(isSelected: true));
    expect(
      tester.getSemantics(find.byKey(const ValueKey('category-icon-category'))),
      isSemantics(isSelected: false),
    );
    semantics.dispose();
  });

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
    ];
    expect(assets.toSet(), hasLength(assets.length));
    for (final asset in assets) {
      expect(File(asset).existsSync(), isTrue, reason: asset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          home: SvgPicture.asset(asset),
        ),
      );
      await tester.runAsync(() => SvgAssetLoader(asset).loadBytes(null));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: asset);
    }
  });

  testWidgets('The llama mascot and its saving scene are bundled', (
    tester,
  ) async {
    for (final asset in [
      MascotImage.asset,
      'assets/images/mascot/llamita_saving.webp',
    ]) {
      final data = await tester.runAsync(() => rootBundle.load(asset));
      expect(data!.lengthInBytes, greaterThan(0), reason: asset);
    }
  });

  test('Avatars use the soft outline and flat fills', () {
    for (final asset in ProfileAvatar.values.map((avatar) => avatar.asset)) {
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

  test('Category artwork uses only its approved colors', () {
    // The fills listed in the design document, the outline and white.
    const allowed = {
      '#F47C68',
      '#6FA3E0',
      '#7CC686',
      '#FACF57',
      '#FFB23E',
      '#F9A352',
      '#C8996B',
      '#BC90E3',
      '#EC85B0',
      '#5FC2BC',
      '#B5DCF5',
      '#FFF6EA',
      '#FDC9BD',
      '#4A3E36',
      '#FFFFFF',
    };
    final unapproved = <String, Set<String>>{};
    for (final key in CategoryOptions.iconKeys) {
      final asset = categoryIconAsset(key);
      final colors = RegExp('#[0-9A-F]{6}')
          .allMatches(File(asset).readAsStringSync())
          .map((match) => match[0]!)
          .toSet();
      final extra = colors.difference(allowed);
      if (extra.isNotEmpty) unapproved[key] = extra;
    }
    expect(unapproved, isEmpty);
  });

  testWidgets('A category tile has a deeper version of its color', (
    tester,
  ) async {
    for (final key in ['home', 'unknown']) {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          home: Center(
            child: CategoryAvatar(iconKey: key, colorArgb: 0xFF93B7E0),
          ),
        ),
      );
      final tile = tester.widget<Container>(find.byType(Container));
      expect(
        (tile.decoration! as BoxDecoration).color,
        Color.lerp(Colors.white, const Color(0xFF93B7E0), 0.7),
      );
      expect(
        tester.widget<CategoryIcon>(find.byType(CategoryIcon)).iconKey,
        key,
      );
      expect(tester.getSize(find.byType(CategoryAvatar)), const Size(40, 40));
    }
    expect(categoryIconAsset('unknown'), categoryIconAsset('category'));
  });
}
