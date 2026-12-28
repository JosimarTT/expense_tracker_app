import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/errors/error_message.dart';
import '../domain/settings_repository.dart';

/// Settings row with a System / Light / Dark menu. The choice applies to the
/// whole app.
class ThemeChoiceTile extends ConsumerStatefulWidget {
  const ThemeChoiceTile({super.key});

  @override
  ConsumerState<ThemeChoiceTile> createState() => _ThemeChoiceTileState();
}

class _ThemeChoiceTileState extends ConsumerState<ThemeChoiceTile> {
  final _menu = GlobalKey<PopupMenuButtonState<ThemeChoice>>();

  static String _label(ThemeChoice choice) => switch (choice) {
    ThemeChoice.system => 'System',
    ThemeChoice.light => 'Light',
    ThemeChoice.dark => 'Dark',
  };

  Future<void> _select(ThemeChoice choice) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(settingsRepositoryProvider).setThemeChoice(choice);
    } on Object catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Could not change the theme: ${errorMessage(error)}'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(themeChoiceProvider).value ?? ThemeChoice.system;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: const Icon(Icons.brightness_6_outlined),
      title: const Text('Theme'),
      trailing: PopupMenuButton<ThemeChoice>(
        key: _menu,
        tooltip: 'Change theme',
        initialValue: selected,
        onSelected: _select,
        itemBuilder: (_) => [
          for (final choice in ThemeChoice.values)
            CheckedPopupMenuItem(
              value: choice,
              checked: choice == selected,
              child: Text(_label(choice)),
            ),
        ],
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _label(selected),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
      onTap: () => _menu.currentState?.showButtonMenu(),
    );
  }
}
