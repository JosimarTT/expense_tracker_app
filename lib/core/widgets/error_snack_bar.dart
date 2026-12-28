import 'package:material_ui/material_ui.dart';

import '../errors/error_message.dart';

/// Reports a failed action, worded as "Could not [action]: reason".
void showErrorSnackBar(
  ScaffoldMessengerState messenger,
  String action,
  Object error,
) {
  messenger.showSnackBar(
    SnackBar(content: Text('Could not $action: ${errorMessage(error)}')),
  );
}
