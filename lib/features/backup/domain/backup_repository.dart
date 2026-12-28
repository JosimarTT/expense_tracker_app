/// What a backup file holds, compared with the data on this device.
class BackupInfo {
  const BackupInfo({required this.createdAt, required this.profiles});

  final DateTime createdAt;
  final List<BackupProfile> profiles;
}

/// One profile of a backup. Transaction counts exclude deleted ones.
class BackupProfile {
  const BackupProfile({
    required this.id,
    required this.name,
    required this.currencyCode,
    required this.transactionCount,
    this.deviceName,
    this.deviceTransactionCount = 0,
    this.sharesName = false,
  });

  final String id;
  final String name;
  final String currencyCode;
  final int transactionCount;

  /// The name of this same profile on the device, which restoring replaces.
  /// Null if restoring adds the profile.
  final String? deviceName;
  final int deviceTransactionCount;

  /// Another profile on the device already has this name.
  final bool sharesName;
}

/// Backs up and restores everything the app stores, as the text of one file.
abstract interface class BackupRepository {
  Future<String> export(DateTime now);

  /// Reads [contents] without changing any data. Throws a [FormatException] if
  /// it is not a backup this version can restore.
  Future<BackupInfo> inspect(String contents);

  /// Restores the profiles in [profileIds], replacing those the device already
  /// has and keeping all other data and settings. Without [profileIds],
  /// replaces all data and settings. A failure changes nothing.
  Future<void> restore(String contents, {Set<String>? profileIds});
}

/// The system's file dialogs for backup files.
abstract interface class BackupFiles {
  /// False if the user cancels.
  Future<bool> save(String fileName, String contents);

  /// The chosen file's text, or null if the user cancels. Throws a
  /// [FormatException] for a file that cannot be a backup.
  Future<String?> pick();
}
