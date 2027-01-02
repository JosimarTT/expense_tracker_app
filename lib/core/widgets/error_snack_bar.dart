import 'package:material_ui/material_ui.dart';

import '../errors/error_message.dart';
import '../l10n/l10n.dart';

/// Reports a failed action; [message] words it with the reason, as in
/// "Could not save: reason".
void showErrorSnackBar(
  ScaffoldMessengerState messenger,
  String Function(AppLocalizations l10n, String reason) message,
  Object error,
) {
  final l10n = messenger.context.l10n;
  messenger.showSnackBar(
    SnackBar(content: Text(message(l10n, errorMessage(l10n, error)))),
  );
}
