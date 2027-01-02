import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/confirm_delete.dart';

class DeleteProfileDialog extends StatefulWidget {
  const DeleteProfileDialog({required this.profileName, super.key});

  final String profileName;

  @override
  State<DeleteProfileDialog> createState() => _DeleteProfileDialogState();
}

class _DeleteProfileDialogState extends State<DeleteProfileDialog> {
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.l10n.deleteProfileTitle),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.deleteProfileMessage(widget.profileName)),
        const SizedBox(height: 16),
        Text(context.l10n.typeToConfirm(context.l10n.deleteWord)),
        const SizedBox(height: 8),
        TextField(
          controller: _confirmation,
          autofocus: true,
          decoration: InputDecoration(labelText: context.l10n.confirmation),
          onChanged: (_) => setState(() {}),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: Text(context.l10n.cancel),
      ),
      FilledButton(
        key: const Key('confirm-delete-profile'),
        style: destructiveButtonStyle(context),
        onPressed: _confirmation.text == context.l10n.deleteWord
            ? () => Navigator.pop(context, true)
            : null,
        child: Text(context.l10n.deleteProfile),
      ),
    ],
  );
}
