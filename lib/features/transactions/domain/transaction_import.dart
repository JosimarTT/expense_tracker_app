import 'transaction_csv.dart';

enum ImportMode {
  /// Adds the rows whose ID the profile does not have.
  add,

  /// Makes the profile's transactions match the file.
  replace,
}

/// What an import writes.
class ImportChanges {
  const ImportChanges({
    this.added = 0,
    this.changed = 0,
    this.deleted = 0,
    this.newCategories = const [],
  });

  final int added;
  final int changed;
  final int deleted;

  /// The names of the categories it creates.
  final List<String> newCategories;

  bool get isEmpty => added == 0 && changed == 0 && deleted == 0;
}

/// What a file holds, compared with the profile's transactions.
class ImportPreview {
  const ImportPreview({
    required this.transactions,
    required this.onDevice,
    required this.withoutId,
    required this.unusedMoney,
    required this.add,
    required this.replace,
    this.ambiguousDate,
  });

  /// The rows the import reads.
  final int transactions;

  /// The rows the profile already has, which adding leaves as they are.
  final int onDevice;
  final int withoutId;

  /// The automatic savings rows it skips.
  final int unusedMoney;
  final ImportChanges add;
  final ImportChanges replace;
  final AmbiguousDate? ambiguousDate;

  ImportChanges changes(ImportMode mode) =>
      mode == ImportMode.add ? add : replace;
}

/// Imports a CSV export into a profile. Both methods take the file's text, and
/// throw a [FormatException] if it cannot be read. [dayFirst] is described at
/// [parseTransactionsCsv].
abstract interface class TransactionImportRepository {
  Future<ImportPreview> preview(
    String profileId,
    String contents, {
    required bool dayFirst,
  });

  /// All or nothing. Returns what was written.
  Future<ImportChanges> import(
    String profileId,
    String contents, {
    required ImportMode mode,
    required bool dayFirst,
  });
}
