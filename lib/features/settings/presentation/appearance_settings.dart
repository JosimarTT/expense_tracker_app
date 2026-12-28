import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_palette.dart';
import '../../../core/errors/error_message.dart';
import '../domain/settings_repository.dart';

/// Settings rows for dark mode and the color palette. The choices apply to the
/// whole app, which follows the device until dark mode is first changed.
class AppearanceSettings extends ConsumerWidget {
  const AppearanceSettings({super.key});

  static String _label(PaletteChoice choice) => switch (choice) {
    PaletteChoice.honey => 'Honey',
    PaletteChoice.sage => 'Sage',
    PaletteChoice.sky => 'Sky',
  };

  Future<void> _save(BuildContext context, Future<void> change) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await change;
    } on Object catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Could not change the appearance: ${errorMessage(error)}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeChoiceProvider).value ?? ThemeChoice.system;
    final palette =
        ref.watch(paletteChoiceProvider).value ?? PaletteChoice.honey;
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
          title: const Text('Dark mode'),
          value: dark,
          onChanged: (on) => _save(
            context,
            ref
                .read(settingsRepositoryProvider)
                .setThemeChoice(on ? ThemeChoice.dark : ThemeChoice.light),
          ),
        ),
        const Divider(height: 1),
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          leading: const Icon(Icons.palette_outlined),
          title: const Text('Color palette'),
          trailing: Text(
            _label(palette),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        Padding(
          // Lines the first 36px circle up with the row titles.
          padding: const EdgeInsets.fromLTRB(50, 0, 16, 8),
          child: Wrap(
            children: [
              for (final choice in PaletteChoice.values)
                _PaletteCircle(
                  key: ValueKey('palette-${choice.name}'),
                  label: _label(choice),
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
