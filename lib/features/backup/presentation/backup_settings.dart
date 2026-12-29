import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../../core/widgets/error_snack_bar.dart';
import 'restore_dialog.dart';

/// Picks a backup file and restores it. With [everything] it replaces all data;
/// otherwise the user chooses profiles. True when data changed.
///
/// [context] and [ref] must outlive the replaced data.
Future<bool> restoreBackup(
  BuildContext context,
  WidgetRef ref, {
  required bool everything,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final contents = await ref.read(backupFilesProvider).pick();
    if (contents == null || !context.mounted) return false;
    final repository = ref.read(backupRepositoryProvider);
    final info = await repository.inspect(contents);
    Set<String>? ids;
    if (!everything) {
      if (!context.mounted) return false;
      ids = await showAdaptiveForm<Set<String>>(
        context: context,
        builder: (_) => RestoreDialog(info),
      );
      if (ids == null || !context.mounted) return false;
      final replaced = [
        for (final profile in info.profiles)
          if (ids.contains(profile.id)) ?profile.deviceName,
      ];
      if (replaced.isNotEmpty) {
        final confirmed = await confirmDelete(
          context,
          title: 'Replace on this device?',
          message:
              '${replaced.map((name) => '"$name"').join(', ')} will be '
              'replaced with the backup. This cannot be undone.',
          confirmLabel: 'Replace',
        );
        if (!confirmed) return false;
      }
    }
    await repository.restore(contents, profileIds: ids);
    final skipped = [
      if (everything)
        for (final profile in info.profiles)
          if (profile.isDamaged) '"${profile.name}"',
    ];
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          skipped.isEmpty
              ? 'Backup restored.'
              : 'Backup restored without ${skipped.join(', ')}, which '
                    '${skipped.length == 1 ? 'is' : 'are'} damaged.',
        ),
      ),
    );
    return true;
  } on Object catch (error) {
    showErrorSnackBar(messenger, 'restore the backup', error);
    return false;
  }
}

/// The Profile tab's export and restore rows.
class BackupSettings extends ConsumerStatefulWidget {
  const BackupSettings({required this.onRestore, super.key});

  /// Null while a restore cannot start. Completes when the restore ends.
  final Future<void> Function()? onRestore;

  @override
  ConsumerState<BackupSettings> createState() => _BackupSettingsState();
}

class _BackupSettingsState extends ConsumerState<BackupSettings> {
  bool _exporting = false;
  bool _restoring = false;

  Future<void> _export() async {
    setState(() => _exporting = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final now = DateTime.now();
      final contents = await ref.read(backupRepositoryProvider).export(now);
      final saved = await ref
          .read(backupFilesProvider)
          .save(
            'expense-tracker-backup-${DateFormat('yyyy-MM-dd').format(now)}.json',
            contents,
          );
      if (saved) {
        messenger.showSnackBar(const SnackBar(content: Text('Backup saved.')));
      }
    } on Object catch (error) {
      showErrorSnackBar(messenger, 'export the backup', error);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _restore() async {
    setState(() => _restoring = true);
    try {
      await widget.onRestore!();
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _exporting || _restoring;
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          ListTile(
            key: const Key('export-backup'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            leading: const Icon(Icons.file_upload_outlined),
            title: const Text('Export backup'),
            subtitle: Text(
              _exporting
                  ? 'Exporting…'
                  : 'Includes all profiles. The file is not encrypted.',
            ),
            enabled: !busy,
            onTap: _export,
          ),
          const Divider(height: 1),
          ListTile(
            key: const Key('restore-backup'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            leading: const Icon(Icons.restore),
            title: const Text('Restore backup'),
            subtitle: Text(
              _restoring
                  ? 'Restoring…'
                  : 'Choose which profiles to bring back.',
            ),
            enabled: !busy && widget.onRestore != null,
            onTap: _restore,
          ),
        ],
      ),
    );
  }
}
