import 'package:material_ui/material_ui.dart';

/// The device's locale, which formats amounts. The app's own locale only sets
/// the language and date order.
String deviceLocale(BuildContext context) =>
    View.of(context).platformDispatcher.locale.toString();
