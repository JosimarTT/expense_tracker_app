enum ProfileAvatar { llama, neko, piggy, kuma, boba }

class LocalProfile {
  const LocalProfile({
    required this.id,
    required this.name,
    required this.currencyCode,
    required this.currencyScale,
    this.autoSavings = false,
    this.avatar = ProfileAvatar.llama,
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

  /// [categoryName] words a starter category from its ID, in the language of
  /// the moment; they are the user's data from then on. English when null.
  Future<void> create(
    LocalProfile profile, {
    String Function(String categoryId)? categoryName,
  });

  /// Renames a profile or changes its avatar; the currency is fixed.
  Future<void> update({
    required String profileId,
    required String name,
    required ProfileAvatar avatar,
  });
  Future<void> deletePermanently(String profileId);
}
