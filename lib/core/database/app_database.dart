import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

@DriftDatabase(include: {'schema.drift'})
class AppDatabase extends _$AppDatabase {
  AppDatabase({String name = 'expense_tracker'})
    : super(driftDatabase(name: name));

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  /// The profile with [profileId], or null if it does not exist or is deleted.
  Future<Profile?> findActiveProfile(String profileId) =>
      (select(profiles)..where(
            (row) => row.profileId.equals(profileId) & row.deletedAt.isNull(),
          ))
          .getSingleOrNull();

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
