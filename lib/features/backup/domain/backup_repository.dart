/// What a backup file holds, shown before restoring it.
class BackupInfo {
  const BackupInfo({
    required this.createdAt,
    required this.profileCount,
    required this.transactionCount,
  });

  final DateTime createdAt;
  final int profileCount;

  /// Excludes deleted transactions.
  final int transactionCount;
}

/// Backs up and restores everything the app stores, as the text of one file.
abstract interface class BackupRepository {
  Future<String> export(DateTime now);

  /// Reads [contents] without changing any data. Throws a [FormatException] if
  /// it is not a backup this version can restore.
  BackupInfo inspect(String contents);

  /// Replaces all data with the backup's. A failure changes nothing.
  Future<void> restore(String contents);
}

/// The system's file dialogs for backup files.
abstract interface class BackupFiles {
  /// False if the user cancels.
  Future<bool> save(String fileName, String contents);

  /// The chosen file's text, or null if the user cancels. Throws a
  /// [FormatException] for a file that cannot be a backup.
  Future<String?> pick();
}
