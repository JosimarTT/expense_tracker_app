class BudgetBucket {
  BudgetBucket({
    required this.id,
    required String name,
    required this.allocationBps,
  }) : name = name.trim() {
    if (id.trim().isEmpty || this.name.isEmpty) {
      throw ArgumentError('Bucket identifier and name must not be empty.');
    }
    if (allocationBps < 0 || allocationBps > 10000) {
      throw ArgumentError.value(
        allocationBps,
        'allocationBps',
        'Each percentage must be between 0% and 100%.',
      );
    }
    if (allocationBps % 100 != 0) {
      throw ArgumentError.value(
        allocationBps,
        'allocationBps',
        'Each percentage must be a whole number.',
      );
    }
  }

  final String id;
  final String name;
  final int allocationBps;
}

class BudgetRule {
  BudgetRule({
    required this.id,
    required this.profileId,
    required String name,
    required DateTime month,
    required Iterable<BudgetBucket> buckets,
  }) : name = name.trim(),
       month = DateTime(month.year, month.month),
       buckets = List.unmodifiable(buckets) {
    if (id.trim().isEmpty || profileId.trim().isEmpty || this.name.isEmpty) {
      throw ArgumentError('Budget identifiers and name must not be empty.');
    }
    if (this.buckets.isEmpty ||
        this.buckets.fold(0, (sum, bucket) => sum + bucket.allocationBps) !=
            10000) {
      throw ArgumentError('Percentages must total exactly 100%.');
    }
    final bucketIds = <String>{};
    for (final bucket in this.buckets) {
      if (!bucketIds.add(bucket.id)) {
        throw ArgumentError(
          'Bucket identifiers must be unique within a budget.',
        );
      }
    }
  }

  final String id;
  final String profileId;
  final String name;

  /// Local first day of the budgeted calendar month.
  final DateTime month;
  final List<BudgetBucket> buckets;

  /// Bounds of [month] in the device's current timezone, `[start, end)`.
  DateTime get periodStart => month.toUtc();
  DateTime get periodEnd => DateTime(month.year, month.month + 1).toUtc();

  /// This rule applied to another [month], which has no budget of its own.
  BudgetRule inMonth(DateTime month) => BudgetRule(
    id: id,
    profileId: profileId,
    name: name,
    month: month,
    buckets: buckets,
  );

  /// Whether the Needs/Wants/Savings editor can represent this rule.
  bool get hasStandardBuckets =>
      buckets.length == 3 &&
      buckets.every(
        (bucket) => const {'needs', 'wants', 'savings'}.contains(bucket.id),
      );
}
