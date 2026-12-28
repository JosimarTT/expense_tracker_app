import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/expense_tracker_app.dart';
import 'app/providers.dart';
import 'core/database/app_database.dart';
import 'dev/sample_data.dart';

/// Development entry point with its own database file, rebuilt on every start
/// according to `--dart-define=DATA=<name>`. See [DebugData] for the names.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final data = DebugData.parse(
    const String.fromEnvironment('DATA', defaultValue: 'data'),
  );
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWith((ref) {
        final database = AppDatabase(name: 'expense_tracker_dev');
        ref.onDispose(database.close);
        return database;
      }),
    ],
  );
  await prepareDebugData(container, data, DateTime.now());
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const ExpenseTrackerApp(),
    ),
  );
}
