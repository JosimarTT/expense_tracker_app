import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../../core/widgets/error_snack_bar.dart';

/// Picks a backup file and replaces all data with it, asking first if
/// [confirm]. True when the data was replaced.
///
/// [context] and [ref] must outlive the replaced data.
Future<bool> restoreBackup(
  BuildContext context,
  WidgetRef ref, {
  required bool confirm,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final contents = await ref.read(backupFilesProvider).pick();
    if (contents == null || !context.mounted) return false;
    final repository = ref.read(backupRepositoryProvider);
    final info = repository.inspect(contents);
    if (confirm) {
      final confirmed = await confirmDelete(
        context,
        title: 'Replace all data?',
        message:
            'This backup from ${DateFormat.yMMMd().format(info.createdAt)} has '
            '${_count(info.profileCount, 'profile')} and '
            '${_count(info.transactionCount, 'transaction')}. All current data '
            'in the app will be replaced. This cannot be undone.',
        confirmLabel: 'Restore',
      );
      if (!confirmed) return false;
    }
    await repository.restore(contents);
    messenger.showSnackBar(const SnackBar(content: Text('Backup restored.')));
    return true;
  } on Object catch (error) {
    showErrorSnackBar(messenger, 'restore the backup', error);
    return false;
  }
}

String _count(int count, String noun) => '$count $noun${count == 1 ? '' : 's'}';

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
              _restoring ? 'Restoring…' : 'Replaces all data in the app.',
            ),
            enabled: !busy && widget.onRestore != null,
            onTap: _restore,
          ),
        ],
      ),
    );
  }
}
