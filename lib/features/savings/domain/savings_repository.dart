abstract interface class SavingsRepository {
  Future<void> setAutoSavings(String profileId, bool enabled, DateTime now);
  Future<void> recalculateUnusedMoney(String profileId, DateTime now);
}
