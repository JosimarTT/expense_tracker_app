import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/adaptive_form.dart';
import '../domain/backup_repository.dart';

/// Chooses which profiles of a backup to restore. Pops with their IDs.
class RestoreDialog extends StatefulWidget {
  const RestoreDialog(this.info, {super.key});

  final BackupInfo info;

  @override
  State<RestoreDialog> createState() => _RestoreDialogState();
}

class _RestoreDialogState extends State<RestoreDialog> {
  late final _selected = {
    for (final profile in widget.info.profiles)
      if (!profile.isDamaged) profile.id,
  };

  String _describe(BackupProfile profile) {
    if (profile.isDamaged) return 'Damaged, cannot be restored';
    final count = profile.transactionCount;
    final transactions = '$count transaction${count == 1 ? '' : 's'}';
    if (profile.deviceName case final name?) {
      return 'Replaces "$name" on this device\n'
          'Device: ${profile.deviceTransactionCount} · Backup: $transactions';
    }
    final same = profile.sharesName ? ' with the same name' : '';
    return 'Adds a new profile$same · $transactions';
  }

  @override
  Widget build(BuildContext context) => AdaptiveForm(
    saving: false,
    dialogWidth: 400,
    title: 'Restore backup',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Backup of ${DateFormat.yMMMd().format(widget.info.createdAt)}. '
          'Profiles you leave unticked stay as they are.',
        ),
        const SizedBox(height: 12),
        for (final profile in widget.info.profiles)
          CheckboxListTile(
            key: Key('restore-${profile.id}'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text('${profile.name} (${profile.currencyCode})'),
            subtitle: Text(_describe(profile)),
            value: _selected.contains(profile.id),
            onChanged: profile.isDamaged
                ? null
                : (value) => setState(
                    () => value!
                        ? _selected.add(profile.id)
                        : _selected.remove(profile.id),
                  ),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _selected.isEmpty
            ? null
            : () => Navigator.pop(context, _selected),
        child: const Text('Restore'),
      ),
    ],
  );
}
