import '../../../core/errors/user_error.dart';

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
    this.isDamaged = false,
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

  /// Some of its data cannot be loaded, so it cannot be restored.
  final bool isDamaged;
}

/// Backs up and restores everything the app stores, as the text of one file.
abstract interface class BackupRepository {
  Future<String> export(DateTime now);

  /// Reads [contents] without changing any data and marks the damaged profiles.
  /// Throws a [FormatException] if it is not a backup this version can restore,
  /// or none of it can be restored.
  Future<BackupInfo> inspect(String contents);

  /// Restores the profiles in [profileIds], replacing those the device already
  /// has and keeping all other data and settings. Without [profileIds],
  /// replaces all data and settings, leaving out damaged profiles. Asking for a
  /// damaged profile throws a [FormatException]. A failure changes nothing.
  Future<void> restore(String contents, {Set<String>? profileIds});
}

/// The system's file dialogs, for backup and exported files.
abstract interface class BackupFiles {
  /// False if the user cancels.
  Future<bool> save(
    String fileName,
    String contents, {
    required String mimeType,
  });

  /// The chosen file's text, or null if the user cancels. Throws a
  /// [UserError] for a file too large to read, or one for [unreadable] if it
  /// is not UTF-8 text.
  Future<String?> pick({required Problem unreadable});
}
