import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/error_snack_bar.dart';
import '../../backup/presentation/backup_settings.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/category_manager_page.dart';
import '../../profiles/presentation/delete_profile_dialog.dart';
import '../../profiles/presentation/profile_dialog.dart';
import '../../schedules/presentation/reminder_settings.dart';
import '../../schedules/presentation/schedules_page.dart';
import '../../settings/presentation/appearance_settings.dart';
import '../../settings/presentation/language_dropdown.dart';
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
          (l10n, reason) => l10n.automaticSavingsFailed(reason),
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
            content: Text(context.l10n.profileDeleted(widget.profile.name)),
          ),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        showErrorSnackBar(
          ScaffoldMessenger.of(context),
          (l10n, reason) => l10n.deleteProfileFailed(reason),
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
          title: context.l10n.sectionProfile,
          rows: [
            ListTile(
              key: const Key('edit-profile'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: const Icon(Icons.edit_outlined),
              title: Text(context.l10n.editProfile),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showProfileDialog(context, existing: profile),
            ),
            ListTile(
              key: const Key('create-profile'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: const Icon(Icons.person_add_alt_1),
              title: Text(context.l10n.createProfile),
              trailing: const Icon(Icons.chevron_right),
              onTap: widget.onCreateProfile,
            ),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              key: const Key('automatic-unused-savings'),
              secondary: const Icon(Icons.savings_outlined),
              title: Text(context.l10n.autoSaveTitle),
              subtitle: Text(context.l10n.autoSaveHint),
              value: profile.autoSavings,
              onChanged: _savingAutomatic ? null : _setAutomaticSavings,
            ),
          ],
        ),
        const SizedBox(height: 12),
        SettingsSection(
          title: context.l10n.sectionManage,
          rows: [
            ListTile(
              key: const Key('manage-categories'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: const Icon(Icons.category_outlined),
              title: Text(context.l10n.manageCategories),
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
              title: Text(context.l10n.scheduledTransactions),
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
        SettingsSection(
          title: context.l10n.sectionApp,
          rows: const [
            ReminderSettings(),
            AppearanceSettings(),
            Padding(padding: EdgeInsets.all(16), child: LanguageDropdown()),
          ],
        ),
        const SizedBox(height: 12),
        BackupSettings(profile: profile, onRestore: widget.onRestoreBackup),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          key: const Key('delete-profile'),
          onPressed: _deleteProfile,
          icon: const Icon(Icons.delete_outline_rounded),
          label: Text(context.l10n.deleteProfile),
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            side: BorderSide(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ],
    );
  }
}
