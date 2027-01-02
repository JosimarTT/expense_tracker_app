import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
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
    final l10n = context.l10n;
    if (profile.isDamaged) return l10n.damagedProfile;
    final count = profile.transactionCount;
    if (profile.deviceName case final name?) {
      return l10n.replacesOnDevice(count, name, profile.deviceTransactionCount);
    }
    return profile.sharesName
        ? l10n.addsProfileSameName(count)
        : l10n.addsProfile(count);
  }

  @override
  Widget build(BuildContext context) => AdaptiveForm(
    saving: false,
    dialogWidth: 400,
    title: context.l10n.restoreBackup,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.l10n.backupOf(
            DateFormat.yMMMd().format(widget.info.createdAt),
          ),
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
        child: Text(context.l10n.cancel),
      ),
      FilledButton(
        onPressed: _selected.isEmpty
            ? null
            : () => Navigator.pop(context, _selected),
        child: Text(context.l10n.restore),
      ),
    ],
  );
}
