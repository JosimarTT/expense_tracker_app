import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/error_snack_bar.dart';
import '../domain/settings_repository.dart';

/// Chooses the app's language. The names of the languages are not translated, so
/// that a speaker finds their own from any language.
class LanguageDropdown extends ConsumerWidget {
  const LanguageDropdown({super.key});

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    LanguageChoice choice,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(settingsRepositoryProvider).setLanguageChoice(choice);
    } on Object catch (error) {
      showErrorSnackBar(
        messenger,
        (l10n, reason) => l10n.languageFailed(reason),
        error,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppDropdown(
    key: const Key('language'),
    value: ref.watch(languageChoiceProvider).value ?? LanguageChoice.system,
    decoration: InputDecoration(
      labelText: context.l10n.language,
      prefixIcon: const Icon(Icons.language_rounded),
    ),
    options: [
      DropdownOption(
        value: LanguageChoice.system,
        label: context.l10n.phoneLanguage,
      ),
      const DropdownOption(value: LanguageChoice.english, label: 'English'),
      const DropdownOption(value: LanguageChoice.spanish, label: 'Español'),
    ],
    onChanged: (choice) => _save(context, ref, choice!),
  );
}
