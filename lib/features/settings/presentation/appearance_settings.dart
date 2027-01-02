import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/error_snack_bar.dart';
import '../../../app/providers.dart';
import '../../../app/theme/app_palette.dart';
import '../domain/settings_repository.dart';

/// Settings rows for dark mode and the color palette. The choices apply to the
/// whole app, which follows the device until dark mode is first changed.
class AppearanceSettings extends ConsumerWidget {
  const AppearanceSettings({super.key});

  static String _label(AppLocalizations l10n, PaletteChoice choice) =>
      switch (choice) {
        PaletteChoice.sky => l10n.paletteSky,
        PaletteChoice.honey => l10n.paletteHoney,
        PaletteChoice.sage => l10n.paletteSage,
      };

  Future<void> _save(BuildContext context, Future<void> change) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await change;
    } on Object catch (error) {
      showErrorSnackBar(
        messenger,
        (l10n, reason) => l10n.appearanceFailed(reason),
        error,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeChoiceProvider).value ?? ThemeChoice.system;
    final palette = ref.watch(paletteChoiceProvider).value ?? PaletteChoice.sky;
    final dark = theme == ThemeChoice.system
        ? MediaQuery.platformBrightnessOf(context) == Brightness.dark
        : theme == ThemeChoice.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          key: const Key('dark-mode'),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          secondary: const Icon(Icons.dark_mode_outlined),
          title: Text(context.l10n.darkMode),
          value: dark,
          onChanged: (on) => _save(
            context,
            ref
                .read(settingsRepositoryProvider)
                .setThemeChoice(on ? ThemeChoice.dark : ThemeChoice.light),
          ),
        ),
        const Divider(height: 1),
        // Not a ListTile: its trailing circles could not move below the title.
        Padding(
          // The last circle's 36px fill ends 16px from the edge.
          padding: const EdgeInsets.fromLTRB(16, 4, 10, 4),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.palette_outlined,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 16),
                  Flexible(
                    child: Text(
                      context.l10n.colorPalette,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final choice in PaletteChoice.values)
                    _PaletteCircle(
                      key: ValueKey('palette-${choice.name}'),
                      label: _label(context.l10n, choice),
                      color: AppPalette.of(choice).primary,
                      selected: choice == palette,
                      onTap: () => _save(
                        context,
                        ref
                            .read(settingsRepositoryProvider)
                            .setPaletteChoice(choice),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PaletteCircle extends StatelessWidget {
  const _PaletteCircle({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    excludeFromSemantics: true,
    child: Semantics(
      label: label,
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: CircleAvatar(
              radius: 18,
              backgroundColor: color,
              child: selected
                  ? Icon(
                      Icons.check,
                      color: Theme.of(context).colorScheme.onPrimary,
                    )
                  : null,
            ),
          ),
        ),
      ),
    ),
  );
}
