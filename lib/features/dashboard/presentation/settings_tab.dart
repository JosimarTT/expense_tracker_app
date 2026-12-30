import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/widgets/error_snack_bar.dart';
import '../../backup/presentation/backup_settings.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/category_manager_page.dart';
import '../../profiles/presentation/delete_profile_dialog.dart';
import '../../profiles/presentation/profile_dialog.dart';
import '../../schedules/presentation/reminder_settings.dart';
import '../../schedules/presentation/schedules_page.dart';
import '../../settings/presentation/appearance_settings.dart';
import '../../settings/presentation/settings_section.dart';

/// The Settings tab below the header.
class SettingsTab extends ConsumerStatefulWidget {
  const SettingsTab({
    required this.profile,
    required this.onCreateProfile,
    required this.onRestoreBackup,
    super.key,
  });

  final LocalProfile profile;

  /// Null while a profile is being created.
  final VoidCallback? onCreateProfile;

  /// Null while a restore cannot start.
  final Future<void> Function()? onRestoreBackup;

  @override
  ConsumerState<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends ConsumerState<SettingsTab> {
  bool _savingAutomatic = false;

  Future<void> _setAutomaticSavings(bool value) async {
    setState(() => _savingAutomatic = true);
    try {
      await ref
          .read(savingsRepositoryProvider)
          .setAutoSavings(widget.profile.id, value, DateTime.now());
    } on Object catch (error) {
      if (mounted) {
        showErrorSnackBar(
          ScaffoldMessenger.of(context),
          'update automatic savings',
          error,
        );
      }
    } finally {
      if (mounted) setState(() => _savingAutomatic = false);
    }
  }

  Future<void> _deleteProfile() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DeleteProfileDialog(profileName: widget.profile.name),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref
          .read(profileRepositoryProvider)
          .deletePermanently(widget.profile.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Profile "${widget.profile.name}" was permanently deleted.',
            ),
          ),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        showErrorSnackBar(
          ScaffoldMessenger.of(context),
          'delete profile',
          error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSection(
          title: 'Profile',
          rows: [
            ListTile(
              key: const Key('edit-profile'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit profile'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showProfileDialog(context, existing: profile),
            ),
            ListTile(
              key: const Key('create-profile'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: const Icon(Icons.person_add_alt_1),
              title: const Text('Create profile'),
              trailing: const Icon(Icons.chevron_right),
              onTap: widget.onCreateProfile,
            ),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              key: const Key('automatic-unused-savings'),
              secondary: const Icon(Icons.savings_outlined),
              title: const Text('Automatically save unused money'),
              subtitle: const Text(
                'Starting this month, record any money left over as savings after month-end, while the app is open or when you next open it. '
                'No money is moved between accounts.',
              ),
              value: profile.autoSavings,
              onChanged: _savingAutomatic ? null : _setAutomaticSavings,
            ),
          ],
        ),
        const SizedBox(height: 12),
        SettingsSection(
          title: 'Manage',
          rows: [
            ListTile(
              key: const Key('manage-categories'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: const Icon(Icons.category_outlined),
              title: const Text('Manage categories'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => CategoryManagerPage(profile: profile),
                ),
              ),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: const Icon(Icons.event_repeat),
              title: const Text('Scheduled transactions'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => SchedulesPage(profile: profile),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const SettingsSection(
          title: 'App',
          rows: [ReminderSettings(), AppearanceSettings()],
        ),
        const SizedBox(height: 12),
        BackupSettings(profile: profile, onRestore: widget.onRestoreBackup),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          key: const Key('delete-profile'),
          onPressed: _deleteProfile,
          icon: const Icon(Icons.delete_outline_rounded),
          label: const Text('Delete profile'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            side: BorderSide(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ],
    );
  }
}
