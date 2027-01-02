import '../../features/transactions/domain/csv_words.dart';
import '../l10n/l10n.dart';
import 'user_error.dart';

/// Text for [error] that is safe to show to the user. Anything but a
/// [UserError] is a technical detail.
String errorMessage(AppLocalizations l10n, Object error) => switch (error) {
  UserError() => _userError(l10n, error),
  _ => l10n.tryAgain,
};

String _userError(AppLocalizations l10n, UserError error) => switch (error) {
  ProblemError(:final problem) => _problem(l10n, problem),
  DecimalPlacesError(:final scale) => l10n.decimalPlaces(scale),
  CsvColumnsError(:final columns) => l10n.csvMissingColumns(
    [for (final column in columns) csvColumnName(l10n.localeName, column)]
        .join(', '),
  ),
  CsvRowError(:final row, :final cause, :final more) => [
    l10n.csvRow(row, _userError(l10n, cause)),
    if (more > 0) l10n.csvMoreRows(more),
  ].join(' '),
  CsvQuoteError(:final row, :final unclosed) => l10n.csvRow(
    row,
    unclosed ? l10n.csvQuoteUnclosed : l10n.csvQuoteMisplaced,
  ),
  CsvValueError(:final field, :final text, :final scale) => switch (field) {
    CsvField.date => l10n.csvBadDate(text),
    CsvField.time => l10n.csvBadTime(text),
    CsvField.currency => l10n.csvBadCurrency(text),
    CsvField.amount => l10n.csvBadAmount(text, scale),
  },
  ScheduleErrors(:final failures) =>
    failures.map((f) => '${f.name}: ${errorMessage(l10n, f.error)}').join('\n'),
};

String _problem(AppLocalizations l10n, Problem problem) => switch (problem) {
  Problem.profileInactive => l10n.problemProfileInactive,
  Problem.profileMissing => l10n.problemProfileMissing,
  Problem.categoryInactive => l10n.problemCategoryInactive,
  Problem.categoryMissing => l10n.problemCategoryMissing,
  Problem.categoryTypeLocked => l10n.problemCategoryTypeLocked,
  Problem.categoryInUse => l10n.problemCategoryInUse,
  Problem.unusedMoneyManaged => l10n.problemUnusedMoneyManaged,
  Problem.unusedMoneyRecalculated => l10n.problemUnusedMoneyRecalculated,
  Problem.unusedMoneyOutOfRange => l10n.problemUnusedMoneyOutOfRange,
  Problem.transactionMissing => l10n.problemTransactionMissing,
  Problem.amountNotPositive => l10n.problemAmountNotPositive,
  Problem.amountAboveZeroOrEmpty => l10n.problemAmountAboveZeroOrEmpty,
  Problem.amountTooLarge => l10n.problemAmountTooLarge,
  Problem.totalsOutOfRange => l10n.problemTotalsOutOfRange,
  Problem.budgetExists => l10n.problemBudgetExists,
  Problem.budgetMissing => l10n.problemBudgetMissing,
  Problem.percentRange => l10n.problemPercentRange,
  Problem.percentWhole => l10n.problemPercentWhole,
  Problem.percentTotal => l10n.problemPercentTotal,
  Problem.chooseCategory => l10n.problemChooseCategory,
  Problem.scheduleMissing => l10n.problemScheduleMissing,
  Problem.scheduleUnusedMoney => l10n.problemScheduleUnusedMoney,
  Problem.scheduleNeedsCategory => l10n.problemScheduleNeedsCategory,
  Problem.scheduleCanceled => l10n.problemScheduleCanceled,
  Problem.scheduleDatesFixed => l10n.problemScheduleDatesFixed,
  Problem.scheduleAmountInterval => l10n.problemScheduleAmountInterval,
  Problem.scheduleEndBeforeStart => l10n.problemScheduleEndBeforeStart,
  Problem.scheduleDateRange => l10n.problemScheduleDateRange,
  Problem.occurrenceNotDue => l10n.problemOccurrenceNotDue,
  Problem.occurrenceProcessed => l10n.problemOccurrenceProcessed,
  Problem.fileTooLarge => l10n.problemFileTooLarge,
  Problem.notABackup => l10n.problemNotABackup,
  Problem.damagedBackup => l10n.problemDamagedBackup,
  Problem.incompatibleBackup => l10n.problemIncompatibleBackup,
  Problem.backupNotWritten => l10n.problemBackupNotWritten,
  Problem.notUtf8 => l10n.problemNotUtf8,
  Problem.csvRepeatedId => l10n.problemCsvRepeatedId,
  Problem.csvType => l10n.problemCsvType,
  Problem.csvEmptyCategory => l10n.problemCsvEmptyCategory,
  Problem.csvPaidValue => l10n.problemCsvPaidValue,
  Problem.csvPaidNotExpense => l10n.problemCsvPaidNotExpense,
};
