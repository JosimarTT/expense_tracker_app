/// A failure the user can act on. Domain and data report what failed, and the
/// UI words it in the app's language.
sealed class UserError implements Exception {
  const UserError();
}

/// The failures that need no values.
enum Problem {
  profileInactive,
  profileMissing,
  categoryInactive,
  categoryMissing,
  categoryTypeLocked,
  categoryInUse,
  unusedMoneyManaged,
  unusedMoneyRecalculated,
  unusedMoneyOutOfRange,
  transactionMissing,
  amountNotPositive,
  amountAboveZeroOrEmpty,
  amountTooLarge,
  totalsOutOfRange,
  budgetExists,
  budgetMissing,
  percentRange,
  percentWhole,
  percentTotal,
  chooseCategory,
  scheduleMissing,
  scheduleUnusedMoney,
  scheduleNeedsCategory,
  scheduleCanceled,
  scheduleDatesFixed,
  scheduleAmountInterval,
  scheduleEndBeforeStart,
  scheduleDateRange,
  occurrenceNotDue,
  occurrenceProcessed,
  fileTooLarge,
  notABackup,
  damagedBackup,
  incompatibleBackup,
  backupNotWritten,
  notUtf8,
  csvRepeatedId,
  csvType,
  csvEmptyCategory,
  csvPaidValue,
  csvPaidNotExpense,
}

final class ProblemError extends UserError {
  const ProblemError(this.problem);

  final Problem problem;

  @override
  String toString() => 'ProblemError(${problem.name})';
}

/// An amount that is not a positive number with at most [scale] places.
final class DecimalPlacesError extends UserError {
  const DecimalPlacesError(this.scale);

  final int scale;
}

/// An imported file without some of the columns, given by their position in an
/// exported file.
final class CsvColumnsError extends UserError {
  const CsvColumnsError(this.columns);

  final List<int> columns;
}

/// An imported row that cannot be read; [more] counts the other such rows.
final class CsvRowError extends UserError {
  const CsvRowError(this.row, this.cause, {this.more = 0});

  /// As a spreadsheet numbers it, from 1 for the header.
  final int row;
  final UserError cause;
  final int more;

  @override
  String toString() => 'CsvRowError($row, $cause, more: $more)';
}

/// A quote of an imported file that breaks [row].
final class CsvQuoteError extends UserError {
  const CsvQuoteError(this.row, {required this.unclosed});

  final int row;
  final bool unclosed;
}

enum CsvField { date, time, currency, amount }

/// A value of an imported row. [text] is the value read, or for a currency the
/// expected code; [scale] applies to amounts.
final class CsvValueError extends UserError {
  const CsvValueError(this.field, this.text, {this.scale = 0});

  final CsvField field;
  final String text;
  final int scale;

  @override
  String toString() => 'CsvValueError(${field.name}, $text)';
}

/// The schedules whose entries could not be posted or skipped.
final class ScheduleErrors extends UserError {
  const ScheduleErrors(this.failures);

  final List<({String name, Object error})> failures;
}
