import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../domain/profile.dart';
import 'profile_avatar.dart';

class ProfileSelector extends StatelessWidget {
  const ProfileSelector({
    required this.profiles,
    required this.selected,
    required this.onSelected,
    this.compact = false,
    this.nameOnly = false,
    super.key,
  });

  final List<LocalProfile> profiles;
  final LocalProfile selected;
  final ValueChanged<String> onSelected;
  final bool compact;

  /// Leaves the currency code out of the closed field.
  final bool nameOnly;

  String _label(LocalProfile profile) =>
      '${profile.name} (${profile.currencyCode})';

  @override
  Widget build(BuildContext context) => AppDropdown<String>(
    key: ValueKey(selected.id),
    value: selected.id,
    style: Theme.of(context).textTheme.titleMedium,
    decoration: InputDecoration(
      labelText: compact ? null : context.l10n.activeProfile,
      fillColor: compact ? Theme.of(context).colorScheme.surface : null,
      contentPadding: compact
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 10)
          : null,
    ),
    options: [
      for (final profile in profiles)
        DropdownOption(
          value: profile.id,
          label: _label(profile),
          fieldLabel: nameOnly ? profile.name : null,
          tooltip: '${_label(profile)} - ${profile.avatar.label}',
          leading: Semantics(
            label: context.l10n.avatarNamed(profile.avatar.label),
            child: ProfileAvatarIcon(avatar: profile.avatar),
          ),
        ),
    ],
    onChanged: (id) {
      if (id != null) onSelected(id);
    },
  );
}
