import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/errors/error_message.dart';
import '../domain/settings_repository.dart';

/// System / Light / Dark pills. The choice applies to the whole app.
class ThemeChoiceCard extends ConsumerWidget {
  const ThemeChoiceCard({super.key});

  Future<void> _select(
    BuildContext context,
    WidgetRef ref,
    ThemeChoice choice,
  ) async {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(themeChoiceProvider).value ?? ThemeChoice.system;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Theme', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final choice in ThemeChoice.values)
                  ChoiceChip(
                    shape: const StadiumBorder(),
                    showCheckmark: false,
                    label: Text(switch (choice) {
                      ThemeChoice.system => 'System',
                      ThemeChoice.light => 'Light',
                      ThemeChoice.dark => 'Dark',
                    }),
                    selected: choice == selected,
                    onSelected: (_) => _select(context, ref, choice),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
