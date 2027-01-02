import 'dart:async';

import 'package:expense_tracker_app/app/providers.dart';
import 'package:expense_tracker_app/app/theme/app_colors.dart';
import 'package:expense_tracker_app/app/theme/app_palette.dart';
import 'package:expense_tracker_app/app/theme/app_theme.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:expense_tracker_app/core/widgets/selection_badge.dart';
import 'package:expense_tracker_app/features/profiles/domain/profile.dart';
import 'package:expense_tracker_app/features/profiles/presentation/currency_widgets.dart';
import 'package:expense_tracker_app/features/profiles/presentation/profile_dialog.dart';
import 'package:expense_tracker_app/features/profiles/presentation/profile_avatar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingRepository implements ProfileRepository {
  _RecordingRepository({this.profiles = const []});

  final created = <LocalProfile>[];
  final updated = <(String, String, ProfileAvatar)>[];
  final List<LocalProfile> profiles;
  var save = Completer<void>();

  @override
  Future<void> create(
    LocalProfile profile, {
    String Function(String categoryId)? categoryName,
  }) {
    created.add(profile);
    return save.future;
  }

  @override
  Future<void> update({
    required String profileId,
    required String name,
    required ProfileAvatar avatar,
  }) {
    updated.add((profileId, name, avatar));
    return save.future;
  }

  @override
  Stream<List<LocalProfile>> watchProfiles() => Stream.value(profiles);

  @override
  Future<void> deletePermanently(String profileId) =>
      throw UnimplementedError();
}

Future<void> _openForm(
  WidgetTester tester,
  _RecordingRepository repository, {
  Size size = const Size(800, 900),
  Brightness brightness = Brightness.light,
  AppPalette palette = AppPalette.honey,
  double scale = 1,
  ValueChanged<String?>? onResult,
  LocalProfile? existing,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [profileRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        theme: AppTheme.build(palette, brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                final result = await showProfileDialog(
                  context,
                  existing: existing,
                );
                onResult?.call(result);
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pump();
}

/// The check in the name field, not the one on the selected avatar.
final _nameCheck = find.descendant(
  of: find.byType(TextFormField),
  matching: find.byType(SelectionBadge),
);

void main() {
  testWidgets('the notice only says that the currency is final', (
    tester,
  ) async {
    await _openForm(tester, _RecordingRepository());

    expect(find.text('Currency cannot be changed later.'), findsOneWidget);
    expect(find.textContaining('this device'), findsNothing);
  });

  testWidgets('a profile name stops at 30 characters', (tester) async {
    await _openForm(tester, _RecordingRepository());
    final name = find.byType(TextFormField);

    await tester.enterText(name, 'a' * 40);

    expect(tester.widget<TextFormField>(name).controller!.text, 'a' * 30);
  });

  testWidgets('the header has no subtitle', (tester) async {
    await _openForm(tester, _RecordingRepository());

    expect(find.text('Create local profile'), findsOneWidget);
    expect(find.text('Make it yours.'), findsNothing);
  });

  for (final brightness in Brightness.values) {
    for (final (size, scale, palette) in [
      (const Size(320, 568), 2.0, AppPalette.honey),
      (const Size(390, 844), 1.0, AppPalette.sage),
      (const Size(1000, 900), 1.0, AppPalette.sky),
    ]) {
      testWidgets('profile form adapts to $brightness at $size, scale $scale', (
        tester,
      ) async {
        final isDark = brightness == Brightness.dark;
        final repository = _RecordingRepository();
        await _openForm(
          tester,
          repository,
          size: size,
          brightness: brightness,
          palette: palette,
          scale: scale,
        );
        expect(
          find.byType(BottomSheet),
          size.width < 600 ? findsOneWidget : findsNothing,
        );
        expect(
          find.byType(Dialog),
          size.width < 600 ? findsNothing : findsOneWidget,
        );
        final llamaStyle = tester
            .widget<OutlinedButton>(find.byKey(const ValueKey('avatar-llama')))
            .style!;
        final llamaBackground = llamaStyle.backgroundColor!.resolve({});
        expect(
          llamaBackground,
          isDark ? palette.darkSurfaceWarm : palette.primarySubtle,
        );
        final llamaBorder = llamaStyle.side!.resolve({})!;
        expect(llamaBorder.color, palette.primary);
        expect(llamaBorder.width, 2);
        final avatarButtons = [
          for (final avatar in ProfileAvatar.values)
            find.byKey(ValueKey('avatar-${avatar.name}')),
        ];
        final avatarWidths = [
          for (final button in avatarButtons) tester.getSize(button).width,
        ];
        expect(
          avatarWidths.reduce((a, b) => a > b ? a : b) -
              avatarWidths.reduce((a, b) => a < b ? a : b),
          lessThan(1),
        );
        final avatarRects = [
          for (final button in avatarButtons) tester.getRect(button),
        ];
        expect(avatarRects.map((rect) => rect.top).toSet(), hasLength(1));
        for (var index = 1; index < avatarRects.length; index++) {
          expect(
            avatarRects[index].left - avatarRects[index - 1].right,
            closeTo(8, 0.01),
          );
        }
        for (final avatar in ProfileAvatar.values) {
          final label = tester.renderObject<RenderParagraph>(
            find.text(avatar.label),
          );
          expect(
            label.size.height,
            lessThan(label.text.style!.fontSize! * scale * 2),
            reason: avatar.label,
          );
        }
        for (final avatar in ProfileAvatar.values.skip(1)) {
          final style = tester
              .widget<OutlinedButton>(
                find.byKey(ValueKey('avatar-${avatar.name}')),
              )
              .style!;
          expect(
            style.backgroundColor!.resolve({}),
            isDark ? palette.darkSurface : palette.surfaceWarm,
          );
        }
        expect(
          find.byKey(const ValueKey('avatar-selected-badge')),
          findsOneWidget,
        );
        final currencyBadge = find.descendant(
          of: find.byKey(const Key('profile-currency')),
          matching: find.byType(CurrencyBadge),
        );
        final badgeContainer = tester.widget<Container>(
          find.descendant(of: currencyBadge, matching: find.byType(Container)),
        );
        expect(
          (badgeContainer.decoration! as BoxDecoration).color,
          Theme.of(tester.element(currencyBadge)).colorScheme.surface,
        );
        expect(
          ((badgeContainer.decoration! as BoxDecoration).border! as Border)
              .top
              .color,
          Theme.of(tester.element(currencyBadge)).colorScheme.outlineVariant,
        );
        expect(
          tester
              .widget<Text>(
                find.descendant(of: currencyBadge, matching: find.text(r'$')),
              )
              .style!
              .color,
          Theme.of(tester.element(currencyBadge)).colorScheme.onSurface,
        );
        final piggyStyle = tester
            .widget<OutlinedButton>(find.byKey(const ValueKey('avatar-piggy')))
            .style!;
        expect(
          piggyStyle.backgroundColor!.resolve({}),
          isDark ? palette.darkSurface : palette.surfaceWarm,
        );
        final selectedChip = tester.widget<ChoiceChip>(
          find.byKey(const ValueKey('quick-currency-USD')),
        );
        expect(selectedChip.selectedColor, palette.primary);
        expect(
          tester
              .widget<Icon>(
                find.descendant(
                  of: find.byKey(const ValueKey('quick-currency-USD')),
                  matching: find.byIcon(Icons.check),
                ),
              )
              .color,
          AppColors.textHeadline,
        );
        expect(selectedChip.elevation, 0);
        expect(selectedChip.pressElevation, 0);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('quick-currency-USD')),
            matching: find.text(r'$'),
          ),
          findsOneWidget,
        );
        await tapVisible(tester, find.byKey(const ValueKey('avatar-piggy')));
        final selectedPiggyStyle = tester
            .widget<OutlinedButton>(find.byKey(const ValueKey('avatar-piggy')))
            .style!;
        expect(
          selectedPiggyStyle.backgroundColor!.resolve({}),
          isDark ? palette.darkSurfaceWarm : palette.primarySubtle,
        );
        await tester.ensureVisible(find.byType(TextFormField));
        await tester.enterText(find.byType(TextFormField), 'Travel');
        await tester.pumpAndSettle();
        expect(_nameCheck, findsOneWidget);
        expect(tester.getSize(_nameCheck), const Size.square(20));
        expect(
          tester
              .widget<CircleAvatar>(
                find.descendant(
                  of: _nameCheck,
                  matching: find.byType(CircleAvatar),
                ),
              )
              .backgroundColor,
          palette.primary,
        );
        final nameCheckIcon = tester.widget<Icon>(
          find.descendant(of: _nameCheck, matching: find.byIcon(Icons.check)),
        );
        expect(nameCheckIcon.color, AppColors.textHeadline);
        expect(nameCheckIcon.semanticLabel, 'Profile name is available');
        await tapVisible(
          tester,
          find.byKey(const ValueKey('quick-currency-JPY')),
        );
        expect(find.byKey(const Key('profile-preview')), findsNothing);
        final noticeStyle =
            tester
                    .widget<Container>(find.byKey(const Key('currency-notice')))
                    .decoration!
                as BoxDecoration;
        expect(
          noticeStyle.color,
          isDark
              ? palette.darkSurfaceWarm
              : palette.primarySubtle.withValues(alpha: 0.7),
        );
        expect(
          noticeStyle.border!.top.color,
          isDark
              ? palette.darkBorder
              : palette.noticeBorder.withValues(alpha: 0.7),
        );
        expect(
          tester
              .widget<Icon>(
                find.descendant(
                  of: find.byKey(const Key('currency-notice')),
                  matching: find.byIcon(Icons.lock_outline),
                ),
              )
              .color,
          palette.progress,
        );
        final avatarButton = find.byKey(const ValueKey('avatar-piggy'));
        final checkCenter = tester.getCenter(
          find.descendant(
            of: find.byKey(const ValueKey('avatar-selected-badge')),
            matching: find.byIcon(Icons.check),
          ),
        );
        final avatarRect = tester.getRect(avatarButton);
        expect(checkCenter.dx, closeTo(avatarRect.right - 5, 1));
        expect(checkCenter.dy, closeTo(avatarRect.top + 5, 1));
        final createMaterial = tester.widget<Material>(
          find.descendant(
            of: find.widgetWithText(FilledButton, 'Create'),
            matching: find.byType(Material),
          ),
        );
        expect(
          createMaterial.shape,
          isA<RoundedRectangleBorder>().having(
            (shape) => shape.borderRadius,
            'borderRadius',
            BorderRadius.circular(16),
          ),
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 240);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Create'));
        expect(repository.created, hasLength(1));
        expect(repository.created.single.avatar, ProfileAvatar.piggy);
        expect(repository.created.single.currencyCode, 'JPY');
        expect(repository.created.single.currencyScale, 0);
        repository.save.complete();
        await tester.pumpAndSettle();
        expect(find.byType(ProfileDialog), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('the example shows the chosen currency with its decimals', (
    tester,
  ) async {
    await _openForm(tester, _RecordingRepository());
    expect(find.text(r'Example: $12,345.67'), findsOneWidget);
    await tapVisible(tester, find.byKey(const ValueKey('quick-currency-JPY')));
    expect(find.text('Example: ¥12,345'), findsOneWidget);
  });

  testWidgets('a new profile starts with the llama, listed first', (
    tester,
  ) async {
    final repository = _RecordingRepository();
    await _openForm(tester, repository);
    final llama = find.byKey(const ValueKey('avatar-llama'));
    for (final avatar in ProfileAvatar.values.skip(1)) {
      expect(
        tester.getTopLeft(llama).dx,
        lessThan(
          tester.getTopLeft(find.byKey(ValueKey('avatar-${avatar.name}'))).dx,
        ),
      );
    }
    await tester.enterText(find.byType(TextFormField), 'Personal');
    await tapVisible(tester, find.text('Create'));
    expect(repository.created.single.avatar, ProfileAvatar.llama);
    repository.save.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('blank names validate inline without saving', (tester) async {
    final repository = _RecordingRepository();
    await _openForm(tester, repository);
    await tester.enterText(find.byType(TextFormField), '   ');
    await tapVisible(tester, find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a profile name.'), findsOneWidget);
    expect(find.text('Enter a profile name.').hitTestable(), findsOneWidget);
    expect(repository.created, isEmpty);
    await tapVisible(tester, find.byTooltip('Close profile creation'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileDialog), findsNothing);
  });

  testWidgets('pending saves block duplicate submissions and dismissal', (
    tester,
  ) async {
    final repository = _RecordingRepository();
    String? savedId;
    await _openForm(tester, repository, onResult: (id) => savedId = id);
    await tester.enterText(find.byType(TextFormField), '  Personal  ');
    await tester.ensureVisible(find.text('Create'));
    final save = tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Create'))
        .onPressed!;
    save();
    save();
    await tester.pump();
    expect(repository.created, hasLength(1));
    expect(repository.created.single.name, 'Personal');
    expect(find.text('Saving...'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField)).enabled,
      isFalse,
    );
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const ValueKey('avatar-kuma')))
          .onPressed,
      isNull,
    );
    final context = tester.element(find.byType(ProfileDialog));
    await Navigator.of(context).maybePop();
    await tester.pump();
    expect(find.byType(ProfileDialog), findsOneWidget);
    await tester.tapAt(const Offset(2, 2));
    await tester.pump();
    expect(find.byType(ProfileDialog), findsOneWidget);
    repository.save.complete();
    await tester.pumpAndSettle();
    expect(savedId, repository.created.single.id);
    expect(find.byType(ProfileDialog), findsNothing);
  });

  testWidgets(
    'save failures are visible and allow retry with the same choices',
    (tester) async {
      final repository = _RecordingRepository();
      await _openForm(tester, repository);
      await tapVisible(tester, find.byKey(const ValueKey('avatar-boba')));
      await tester.enterText(find.byType(TextFormField), 'Coffee');
      await tapVisible(
        tester,
        find.byKey(const ValueKey('quick-currency-BRL')),
      );
      await tapVisible(tester, find.text('Create'));
      repository.save.completeError(StateError('disk full'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Could not create profile:'), findsOneWidget);
      expect(find.textContaining('Please try again.'), findsOneWidget);
      expect(find.byType(ProfileDialog), findsOneWidget);
      repository.save = Completer<void>();
      await tapVisible(tester, find.text('Create'));
      expect(repository.created, hasLength(2));
      expect(repository.created.last.avatar, ProfileAvatar.boba);
      expect(repository.created.last.currencyCode, 'BRL');
      expect(repository.created.last.name, 'Coffee');
      repository.save.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ProfileDialog), findsNothing);
    },
  );

  testWidgets('currency picker cancellation preserves form choices', (
    tester,
  ) async {
    final repository = _RecordingRepository();
    await _openForm(tester, repository);
    await tapVisible(tester, find.byKey(const ValueKey('quick-currency-EUR')));
    await tapVisible(tester, find.byKey(const Key('profile-currency')));
    await tester.pumpAndSettle();
    expect(find.text('Choose currency'), findsOneWidget);
    await tester.ensureVisible(find.text('Cancel').last);
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
    expect(find.text('EUR - Euro'), findsOneWidget);
    await tapVisible(tester, find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repository.created, isEmpty);
    expect(find.byType(ProfileDialog), findsNothing);
  });

  testWidgets('duplicate profile names are rejected case-insensitively', (
    tester,
  ) async {
    final repository = _RecordingRepository(
      profiles: const [
        LocalProfile(
          id: 'existing',
          name: 'Personal',
          currencyCode: 'USD',
          currencyScale: 2,
        ),
      ],
    );
    await _openForm(tester, repository);
    await tester.enterText(find.byType(TextFormField), ' personal ');
    await tester.pumpAndSettle();
    expect(
      find.text('A profile with this name already exists.'),
      findsOneWidget,
    );
    expect(_nameCheck, findsNothing);
    await tapVisible(tester, find.text('Create'));
    await tester.pumpAndSettle();
    expect(repository.created, isEmpty);
    expect(find.byType(ProfileDialog), findsOneWidget);
  });

  testWidgets(
    'editing prefills, checks other names and keeps input on failure',
    (tester) async {
      const personal = LocalProfile(
        id: 'p',
        name: 'Personal',
        currencyCode: 'EUR',
        currencyScale: 2,
        avatar: ProfileAvatar.kuma,
      );
      final repository = _RecordingRepository(
        profiles: const [
          personal,
          LocalProfile(
            id: 'w',
            name: 'Work',
            currencyCode: 'USD',
            currencyScale: 2,
          ),
        ],
      );
      String? savedId;
      await _openForm(
        tester,
        repository,
        existing: personal,
        onResult: (id) => savedId = id,
      );
      expect(find.text('Edit profile'), findsOneWidget);
      expect(find.text('Create'), findsNothing);
      expect(find.text('PROFILE CURRENCY'), findsNothing);
      expect(find.byKey(const Key('profile-currency')), findsNothing);
      expect(find.byKey(const Key('currency-notice')), findsNothing);
      expect(find.widgetWithText(TextFormField, 'Personal'), findsOneWidget);
      expect(_nameCheck, findsOneWidget);

      await tester.enterText(find.byType(TextFormField), ' work ');
      await tapVisible(tester, find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        find.text('A profile with this name already exists.'),
        findsOneWidget,
      );
      expect(repository.updated, isEmpty);

      await tester.enterText(find.byType(TextFormField), 'PERSONAL');
      await tapVisible(tester, find.text('Save'));
      repository.save.completeError(StateError('disk full'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Could not update profile:'), findsOneWidget);

      repository.save = Completer<void>()..complete();
      await tapVisible(tester, find.text('Save'));
      await tester.pumpAndSettle();
      expect(repository.updated.last, ('p', 'PERSONAL', ProfileAvatar.kuma));
      expect(repository.created, isEmpty);
      expect(savedId, 'p');
      expect(find.byType(ProfileDialog), findsNothing);
    },
  );
}
