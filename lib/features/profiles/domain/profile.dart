enum ProfileAvatar { neko, piggy, kuma, boba }

class LocalProfile {
  const LocalProfile({
    required this.id,
    required this.name,
    required this.currencyCode,
    required this.currencyScale,
    this.autoSavings = false,
    this.avatar = ProfileAvatar.neko,
  });

  final String id;
  final String name;
  final String currencyCode;
  final int currencyScale;
  final bool autoSavings;
  final ProfileAvatar avatar;
}

abstract interface class ProfileRepository {
  Stream<List<LocalProfile>> watchProfiles();
  Future<void> create(LocalProfile profile);
  Future<void> deletePermanently(String profileId);
}
