import '../../../core/l10n/l10n.dart';
import '../domain/budget_rule.dart';

/// The three buckets of the app's budgets are named in its language; any other
/// keeps its stored name.
String bucketName(AppLocalizations l10n, BudgetBucket bucket) =>
    switch (bucket.id) {
      'needs' => l10n.needs,
      'wants' => l10n.wants,
      'savings' => l10n.typeSavings,
      _ => bucket.name,
    };
