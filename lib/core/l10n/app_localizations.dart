import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @phoneLanguage.
  ///
  /// In en, this message translates to:
  /// **'Phone language'**
  String get phoneLanguage;

  /// No description provided for @problemProfileInactive.
  ///
  /// In en, this message translates to:
  /// **'The selected profile is no longer active.'**
  String get problemProfileInactive;

  /// No description provided for @problemProfileMissing.
  ///
  /// In en, this message translates to:
  /// **'The selected profile no longer exists.'**
  String get problemProfileMissing;

  /// No description provided for @problemCategoryInactive.
  ///
  /// In en, this message translates to:
  /// **'The selected category is no longer active.'**
  String get problemCategoryInactive;

  /// No description provided for @problemCategoryMissing.
  ///
  /// In en, this message translates to:
  /// **'No category found.'**
  String get problemCategoryMissing;

  /// No description provided for @problemCategoryTypeLocked.
  ///
  /// In en, this message translates to:
  /// **'A category with history cannot change transaction type. Archive it and create a new category instead.'**
  String get problemCategoryTypeLocked;

  /// No description provided for @problemCategoryInUse.
  ///
  /// In en, this message translates to:
  /// **'This category has transactions or unfinished schedules. Archive it instead.'**
  String get problemCategoryInUse;

  /// No description provided for @problemUnusedMoneyManaged.
  ///
  /// In en, this message translates to:
  /// **'Unused money is managed by automatic savings and cannot be changed.'**
  String get problemUnusedMoneyManaged;

  /// No description provided for @problemUnusedMoneyRecalculated.
  ///
  /// In en, this message translates to:
  /// **'Unused money savings are recalculated automatically. Edit the source transactions instead.'**
  String get problemUnusedMoneyRecalculated;

  /// No description provided for @problemUnusedMoneyOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Unused money exceeds the supported amount range.'**
  String get problemUnusedMoneyOutOfRange;

  /// No description provided for @problemTransactionMissing.
  ///
  /// In en, this message translates to:
  /// **'No active transaction found in the selected profile.'**
  String get problemTransactionMissing;

  /// No description provided for @problemAmountNotPositive.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than zero.'**
  String get problemAmountNotPositive;

  /// No description provided for @problemAmountTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The amount is too large.'**
  String get problemAmountTooLarge;

  /// No description provided for @problemTotalsOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Monthly totals exceed the supported range.'**
  String get problemTotalsOutOfRange;

  /// No description provided for @problemBudgetExists.
  ///
  /// In en, this message translates to:
  /// **'This profile already has a budget for this month.'**
  String get problemBudgetExists;

  /// No description provided for @problemBudgetMissing.
  ///
  /// In en, this message translates to:
  /// **'No active budget found in the selected profile.'**
  String get problemBudgetMissing;

  /// No description provided for @problemPercentRange.
  ///
  /// In en, this message translates to:
  /// **'Each percentage must be between 0% and 100%.'**
  String get problemPercentRange;

  /// No description provided for @problemPercentWhole.
  ///
  /// In en, this message translates to:
  /// **'Each percentage must be a whole number.'**
  String get problemPercentWhole;

  /// No description provided for @problemPercentTotal.
  ///
  /// In en, this message translates to:
  /// **'Percentages must total exactly 100%.'**
  String get problemPercentTotal;

  /// No description provided for @problemChooseCategory.
  ///
  /// In en, this message translates to:
  /// **'Choose an active category.'**
  String get problemChooseCategory;

  /// No description provided for @problemScheduleMissing.
  ///
  /// In en, this message translates to:
  /// **'The schedule no longer exists.'**
  String get problemScheduleMissing;

  /// No description provided for @problemScheduleUnusedMoney.
  ///
  /// In en, this message translates to:
  /// **'Unused money is reserved for automatic month-end savings.'**
  String get problemScheduleUnusedMoney;

  /// No description provided for @problemScheduleNeedsCategory.
  ///
  /// In en, this message translates to:
  /// **'Choose an active profile and a matching active category.'**
  String get problemScheduleNeedsCategory;

  /// No description provided for @problemScheduleCanceled.
  ///
  /// In en, this message translates to:
  /// **'A canceled schedule cannot be restored.'**
  String get problemScheduleCanceled;

  /// No description provided for @problemScheduleDatesFixed.
  ///
  /// In en, this message translates to:
  /// **'Create a new schedule to change its first date or recurrence.'**
  String get problemScheduleDatesFixed;

  /// No description provided for @problemScheduleAmountInterval.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive amount and an interval from 1 to 999.'**
  String get problemScheduleAmountInterval;

  /// No description provided for @problemScheduleEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'End date cannot be before the first date.'**
  String get problemScheduleEndBeforeStart;

  /// No description provided for @problemScheduleDateRange.
  ///
  /// In en, this message translates to:
  /// **'Schedule dates must be between 1900 and 2200.'**
  String get problemScheduleDateRange;

  /// No description provided for @problemOccurrenceNotDue.
  ///
  /// In en, this message translates to:
  /// **'This occurrence is not due or the schedule is paused.'**
  String get problemOccurrenceNotDue;

  /// No description provided for @problemOccurrenceProcessed.
  ///
  /// In en, this message translates to:
  /// **'This occurrence was already processed. Refresh and try again.'**
  String get problemOccurrenceProcessed;

  /// No description provided for @problemFileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This file is too large.'**
  String get problemFileTooLarge;

  /// No description provided for @problemNotABackup.
  ///
  /// In en, this message translates to:
  /// **'This file is not a Llamita backup.'**
  String get problemNotABackup;

  /// No description provided for @problemDamagedBackup.
  ///
  /// In en, this message translates to:
  /// **'This backup is damaged or incomplete.'**
  String get problemDamagedBackup;

  /// No description provided for @problemIncompatibleBackup.
  ///
  /// In en, this message translates to:
  /// **'This backup was made by an incompatible version of the app.'**
  String get problemIncompatibleBackup;

  /// No description provided for @problemBackupNotWritten.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be written. Your data was not changed.'**
  String get problemBackupNotWritten;

  /// No description provided for @problemNotUtf8.
  ///
  /// In en, this message translates to:
  /// **'This file is not UTF-8 text. Save it as \"CSV UTF-8\" and try again.'**
  String get problemNotUtf8;

  /// No description provided for @problemCsvRepeatedId.
  ///
  /// In en, this message translates to:
  /// **'This ID is used by an earlier row.'**
  String get problemCsvRepeatedId;

  /// No description provided for @problemCsvType.
  ///
  /// In en, this message translates to:
  /// **'The type must be Income, Expense or Savings.'**
  String get problemCsvType;

  /// No description provided for @problemCsvEmptyCategory.
  ///
  /// In en, this message translates to:
  /// **'The category is empty.'**
  String get problemCsvEmptyCategory;

  /// No description provided for @problemCsvPaidValue.
  ///
  /// In en, this message translates to:
  /// **'\"Paid from savings\" must be Yes or No.'**
  String get problemCsvPaidValue;

  /// No description provided for @problemCsvPaidNotExpense.
  ///
  /// In en, this message translates to:
  /// **'Only an expense can be paid from savings.'**
  String get problemCsvPaidNotExpense;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Please try again.'**
  String get tryAgain;

  /// No description provided for @decimalPlaces.
  ///
  /// In en, this message translates to:
  /// **'Use a positive number with at most {scale} decimal places.'**
  String decimalPlaces(int scale);

  /// No description provided for @csvMissingColumns.
  ///
  /// In en, this message translates to:
  /// **'The file is missing these columns: {columns}.'**
  String csvMissingColumns(String columns);

  /// No description provided for @csvRow.
  ///
  /// In en, this message translates to:
  /// **'Row {row}: {problem}'**
  String csvRow(int row, String problem);

  /// No description provided for @csvMoreRows.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more row has problems.} other{{count} more rows have problems.}}'**
  String csvMoreRows(int count);

  /// No description provided for @csvQuoteMisplaced.
  ///
  /// In en, this message translates to:
  /// **'A quote is misplaced.'**
  String get csvQuoteMisplaced;

  /// No description provided for @csvQuoteUnclosed.
  ///
  /// In en, this message translates to:
  /// **'A quote is not closed.'**
  String get csvQuoteUnclosed;

  /// No description provided for @csvBadDate.
  ///
  /// In en, this message translates to:
  /// **'The date \"{text}\" cannot be read. Use YYYY-MM-DD.'**
  String csvBadDate(String text);

  /// No description provided for @csvBadTime.
  ///
  /// In en, this message translates to:
  /// **'The time \"{text}\" cannot be read. Use HH:MM.'**
  String csvBadTime(String text);

  /// No description provided for @csvBadCurrency.
  ///
  /// In en, this message translates to:
  /// **'The currency must be {code}.'**
  String csvBadCurrency(String code);

  /// No description provided for @csvBadAmount.
  ///
  /// In en, this message translates to:
  /// **'The amount \"{text}\" cannot be read. Use a number above zero without grouping, with at most {scale} decimal places.'**
  String csvBadAmount(String text, int scale);

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get saving;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @clearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get clearDate;

  /// No description provided for @typeIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get typeIncome;

  /// No description provided for @typeExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get typeExpense;

  /// No description provided for @typeSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get typeSavings;

  /// No description provided for @saveTransactionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save transaction: {reason}'**
  String saveTransactionFailed(String reason);

  /// No description provided for @overLimit.
  ///
  /// In en, this message translates to:
  /// **'{category} is {amount} over its monthly limit.'**
  String overLimit(String category, String amount);

  /// No description provided for @paidFromSavings.
  ///
  /// In en, this message translates to:
  /// **'Paid from savings'**
  String get paidFromSavings;

  /// No description provided for @savingsLeft.
  ///
  /// In en, this message translates to:
  /// **'Savings left: {amount}'**
  String savingsLeft(String amount);

  /// No description provided for @addTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add transaction'**
  String get addTransaction;

  /// No description provided for @editTransaction.
  ///
  /// In en, this message translates to:
  /// **'Edit transaction'**
  String get editTransaction;

  /// No description provided for @amountIn.
  ///
  /// In en, this message translates to:
  /// **'Amount ({code})'**
  String amountIn(String code);

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @notesOptional.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get notesOptional;

  /// No description provided for @transactionNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Add details about this transaction'**
  String get transactionNotesHint;

  /// No description provided for @duplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicate;

  /// No description provided for @importNew.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} new.}}'**
  String importNew(int count);

  /// No description provided for @importKept.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The one already on this device stays as it is.} other{The {count} already on this device stay as they are.}}'**
  String importKept(int count);

  /// No description provided for @importMatch.
  ///
  /// In en, this message translates to:
  /// **'Match the file: {added} added, {changed} changed, {deleted} deleted. Budgets and schedules stay.'**
  String importMatch(int added, int changed, int deleted);

  /// No description provided for @importNewCategories.
  ///
  /// In en, this message translates to:
  /// **'New categories: {names}. New expense categories count as Wants.'**
  String importNewCategories(String names);

  /// No description provided for @importWithoutId.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 row without an ID will be added as new, again on every Add.} other{{count} rows without an ID will be added as new, again on every Add.}}'**
  String importWithoutId(int count);

  /// No description provided for @importUnusedMoney.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 \"Unused money\" row skipped: the app calculates them.} other{{count} \"Unused money\" rows skipped: the app calculates them.}}'**
  String importUnusedMoney(int count);

  /// No description provided for @importTitle.
  ///
  /// In en, this message translates to:
  /// **'Import transactions'**
  String get importTitle;

  /// No description provided for @importSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transaction for \"{profile}\".} other{{count} transactions for \"{profile}\".}}'**
  String importSummary(int count, String profile);

  /// No description provided for @dateOrder.
  ///
  /// In en, this message translates to:
  /// **'Date order'**
  String get dateOrder;

  /// No description provided for @dayFirstExample.
  ///
  /// In en, this message translates to:
  /// **'Day first: {text} is {date}'**
  String dayFirstExample(String text, String date);

  /// No description provided for @dayFirst.
  ///
  /// In en, this message translates to:
  /// **'Day first'**
  String get dayFirst;

  /// No description provided for @monthFirstExample.
  ///
  /// In en, this message translates to:
  /// **'Month first: {text} is {date}'**
  String monthFirstExample(String text, String date);

  /// No description provided for @monthFirst.
  ///
  /// In en, this message translates to:
  /// **'Month first'**
  String get monthFirst;

  /// No description provided for @dateReadAs.
  ///
  /// In en, this message translates to:
  /// **'{text} is read as {date}.'**
  String dateReadAs(String text, String date);

  /// No description provided for @importAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get importAdd;

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replace;

  /// No description provided for @importAction.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importAction;

  /// No description provided for @replaceOnDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace on this device?'**
  String get replaceOnDeviceTitle;

  /// No description provided for @replaceOnDeviceMessage.
  ///
  /// In en, this message translates to:
  /// **'{names} will be replaced with the backup. This cannot be undone.'**
  String replaceOnDeviceMessage(String names);

  /// No description provided for @backupRestored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored.'**
  String get backupRestored;

  /// No description provided for @backupRestoredWithout.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Backup restored without {names}, which is damaged.} other{Backup restored without {names}, which are damaged.}}'**
  String backupRestoredWithout(int count, String names);

  /// No description provided for @restoreBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore the backup: {reason}'**
  String restoreBackupFailed(String reason);

  /// No description provided for @backUpFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not back up your data: {reason}'**
  String backUpFailed(String reason);

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export the transactions: {reason}'**
  String exportFailed(String reason);

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not import the transactions: {reason}'**
  String importFailed(String reason);

  /// No description provided for @automaticSavingsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update automatic savings: {reason}'**
  String automaticSavingsFailed(String reason);

  /// No description provided for @deleteProfileFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete profile: {reason}'**
  String deleteProfileFailed(String reason);

  /// No description provided for @appearanceFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change the appearance: {reason}'**
  String appearanceFailed(String reason);

  /// No description provided for @languageFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change the language: {reason}'**
  String languageFailed(String reason);

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved.'**
  String get backupSaved;

  /// No description provided for @nothingToExport.
  ///
  /// In en, this message translates to:
  /// **'No transactions to export.'**
  String get nothingToExport;

  /// No description provided for @exported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Exported 1 transaction.} other{Exported {count} transactions.}}'**
  String exported(int count);

  /// No description provided for @replaceTransactionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace transactions?'**
  String get replaceTransactionsTitle;

  /// No description provided for @replaceTransactionsMessage.
  ///
  /// In en, this message translates to:
  /// **'To match the file, \"{profile}\" gets {added} added, {changed} changed and {deleted} deleted. This cannot be undone.'**
  String replaceTransactionsMessage(
    String profile,
    int added,
    int changed,
    int deleted,
  );

  /// No description provided for @importedAdded.
  ///
  /// In en, this message translates to:
  /// **'Imported: {added} added.'**
  String importedAdded(int added);

  /// No description provided for @importedAll.
  ///
  /// In en, this message translates to:
  /// **'Imported: {added} added, {changed} changed, {deleted} deleted.'**
  String importedAll(int added, int changed, int deleted);

  /// No description provided for @sectionBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get sectionBackup;

  /// No description provided for @backUpData.
  ///
  /// In en, this message translates to:
  /// **'Back up data'**
  String get backUpData;

  /// No description provided for @savingEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get savingEllipsis;

  /// No description provided for @backUpHint.
  ///
  /// In en, this message translates to:
  /// **'Save everything to a file. The file is not encrypted.'**
  String get backUpHint;

  /// No description provided for @restoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore backup'**
  String get restoreBackup;

  /// No description provided for @restoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring…'**
  String get restoring;

  /// No description provided for @restoreHint.
  ///
  /// In en, this message translates to:
  /// **'Get your data back from a backup file.'**
  String get restoreHint;

  /// No description provided for @sectionSpreadsheet.
  ///
  /// In en, this message translates to:
  /// **'Spreadsheet'**
  String get sectionSpreadsheet;

  /// No description provided for @exportTransactions.
  ///
  /// In en, this message translates to:
  /// **'Export transactions'**
  String get exportTransactions;

  /// No description provided for @exporting.
  ///
  /// In en, this message translates to:
  /// **'Exporting…'**
  String get exporting;

  /// No description provided for @exportHint.
  ///
  /// In en, this message translates to:
  /// **'Open \"{profile}\" transactions in a spreadsheet.'**
  String exportHint(String profile);

  /// No description provided for @importing.
  ///
  /// In en, this message translates to:
  /// **'Importing…'**
  String get importing;

  /// No description provided for @importHint.
  ///
  /// In en, this message translates to:
  /// **'Add or replace \"{profile}\" transactions from a CSV file.'**
  String importHint(String profile);

  /// No description provided for @damagedProfile.
  ///
  /// In en, this message translates to:
  /// **'Damaged, cannot be restored'**
  String get damagedProfile;

  /// No description provided for @replacesOnDevice.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Replaces \"{name}\" on this device\nDevice: {device} · Backup: 1 transaction} other{Replaces \"{name}\" on this device\nDevice: {device} · Backup: {count} transactions}}'**
  String replacesOnDevice(int count, String name, int device);

  /// No description provided for @addsProfile.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Adds a new profile · 1 transaction} other{Adds a new profile · {count} transactions}}'**
  String addsProfile(int count);

  /// No description provided for @addsProfileSameName.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Adds a new profile with the same name · 1 transaction} other{Adds a new profile with the same name · {count} transactions}}'**
  String addsProfileSameName(int count);

  /// No description provided for @backupOf.
  ///
  /// In en, this message translates to:
  /// **'Backup of {date}. Profiles you leave unticked stay as they are.'**
  String backupOf(String date);

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @paletteSky.
  ///
  /// In en, this message translates to:
  /// **'Sky'**
  String get paletteSky;

  /// No description provided for @paletteHoney.
  ///
  /// In en, this message translates to:
  /// **'Honey'**
  String get paletteHoney;

  /// No description provided for @paletteSage.
  ///
  /// In en, this message translates to:
  /// **'Sage'**
  String get paletteSage;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get darkMode;

  /// No description provided for @colorPalette.
  ///
  /// In en, this message translates to:
  /// **'Color palette'**
  String get colorPalette;

  /// No description provided for @sectionProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get sectionProfile;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @createProfile.
  ///
  /// In en, this message translates to:
  /// **'Create profile'**
  String get createProfile;

  /// No description provided for @autoSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Automatically save unused money'**
  String get autoSaveTitle;

  /// No description provided for @autoSaveHint.
  ///
  /// In en, this message translates to:
  /// **'Starting this month, record any money left over as savings after month-end, while the app is open or when you next open it. No money is moved between accounts.'**
  String get autoSaveHint;

  /// No description provided for @sectionManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get sectionManage;

  /// No description provided for @manageCategories.
  ///
  /// In en, this message translates to:
  /// **'Manage categories'**
  String get manageCategories;

  /// No description provided for @scheduledTransactions.
  ///
  /// In en, this message translates to:
  /// **'Scheduled transactions'**
  String get scheduledTransactions;

  /// No description provided for @sectionApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get sectionApp;

  /// No description provided for @deleteProfile.
  ///
  /// In en, this message translates to:
  /// **'Delete profile'**
  String get deleteProfile;

  /// No description provided for @profileDeleted.
  ///
  /// In en, this message translates to:
  /// **'Profile \"{name}\" was permanently deleted.'**
  String profileDeleted(String name);

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get tabTransactions;

  /// No description provided for @tabStats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get tabStats;

  /// No description provided for @tabSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// No description provided for @backToMonths.
  ///
  /// In en, this message translates to:
  /// **'Back to monthly view'**
  String get backToMonths;

  /// No description provided for @previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @previousYear.
  ///
  /// In en, this message translates to:
  /// **'Previous year'**
  String get previousYear;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @nextYear.
  ///
  /// In en, this message translates to:
  /// **'Next year'**
  String get nextYear;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Category, notes or amount'**
  String get searchHint;

  /// No description provided for @closeSearch.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get closeSearch;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @searchStats.
  ///
  /// In en, this message translates to:
  /// **'Search statistics'**
  String get searchStats;

  /// No description provided for @searchTransactions.
  ///
  /// In en, this message translates to:
  /// **'Search transactions'**
  String get searchTransactions;

  /// No description provided for @filterStats.
  ///
  /// In en, this message translates to:
  /// **'Filter statistics'**
  String get filterStats;

  /// No description provided for @filterTransactions.
  ///
  /// In en, this message translates to:
  /// **'Filter and sort transactions'**
  String get filterTransactions;

  /// No description provided for @rememberProfileFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not remember the selected profile: {reason}'**
  String rememberProfileFailed(String reason);

  /// No description provided for @restoreTransactionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore transaction: {reason}'**
  String restoreTransactionFailed(String reason);

  /// No description provided for @deleteTransactionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete transaction: {reason}'**
  String deleteTransactionFailed(String reason);

  /// No description provided for @deleteBudgetFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete budget: {reason}'**
  String deleteBudgetFailed(String reason);

  /// No description provided for @profilesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load local profiles. Your data has not been reset.'**
  String get profilesLoadFailed;

  /// No description provided for @transactionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Transaction deleted.'**
  String get transactionDeleted;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @deleteBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete budget?'**
  String get deleteBudgetTitle;

  /// No description provided for @deleteBudgetMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete the budget set in {month}? Months that use it go back to the budget before it, or to none. Your transactions are kept.'**
  String deleteBudgetMessage(String month);

  /// No description provided for @profileLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this profile. Try again.'**
  String get profileLoadFailed;

  /// No description provided for @totalsExceeded.
  ///
  /// In en, this message translates to:
  /// **'Monthly totals exceed the supported range. Edit or delete an entry to calculate totals.'**
  String get totalsExceeded;

  /// No description provided for @transactionsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load transactions. Try again.'**
  String get transactionsLoadFailed;

  /// No description provided for @noFilterMatches.
  ///
  /// In en, this message translates to:
  /// **'No transactions match your filters.'**
  String get noFilterMatches;

  /// No description provided for @notFiltered.
  ///
  /// In en, this message translates to:
  /// **'Not affected by filters'**
  String get notFiltered;

  /// No description provided for @needs.
  ///
  /// In en, this message translates to:
  /// **'Needs'**
  String get needs;

  /// No description provided for @wants.
  ///
  /// In en, this message translates to:
  /// **'Wants'**
  String get wants;

  /// No description provided for @removeFilter.
  ///
  /// In en, this message translates to:
  /// **'Remove {label} filter'**
  String removeFilter(String label);

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @archivedName.
  ///
  /// In en, this message translates to:
  /// **'{name} (archived)'**
  String archivedName(String name);

  /// No description provided for @categoryLimits.
  ///
  /// In en, this message translates to:
  /// **'Category limits'**
  String get categoryLimits;

  /// No description provided for @amountOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} over'**
  String amountOver(String amount);

  /// No description provided for @amountLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String amountLeft(String amount);

  /// No description provided for @amountOf.
  ///
  /// In en, this message translates to:
  /// **'{amount} of {total}'**
  String amountOf(String amount, String total);

  /// No description provided for @spendingOf.
  ///
  /// In en, this message translates to:
  /// **'{name} spending'**
  String spendingOf(String name);

  /// No description provided for @emptyMonth.
  ///
  /// In en, this message translates to:
  /// **'No transactions in {month}!'**
  String emptyMonth(String month);

  /// No description provided for @emptyHint.
  ///
  /// In en, this message translates to:
  /// **'A fresh start for your money. Log your first coffee, grocery run, or paycheck to get started.'**
  String get emptyHint;

  /// No description provided for @addFirstTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add first transaction'**
  String get addFirstTransaction;

  /// No description provided for @expenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expenses;

  /// No description provided for @incomeLabel.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get incomeLabel;

  /// No description provided for @savingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get savingsLabel;

  /// No description provided for @fromIncomeAndSavings.
  ///
  /// In en, this message translates to:
  /// **'From income {income} · From savings {savings}'**
  String fromIncomeAndSavings(String income, String savings);

  /// No description provided for @savedLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String savedLeft(String amount);

  /// No description provided for @percentOfIncome.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of income'**
  String percentOfIncome(String percent);

  /// No description provided for @recentTransactions.
  ///
  /// In en, this message translates to:
  /// **'Recent transactions'**
  String get recentTransactions;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days} days ago'**
  String daysAgo(int days);

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @goalsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load savings goals. Retry'**
  String get goalsLoadFailed;

  /// No description provided for @savingsGoals.
  ///
  /// In en, this message translates to:
  /// **'Savings goals'**
  String get savingsGoals;

  /// No description provided for @manage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get manage;

  /// No description provided for @manageGoals.
  ///
  /// In en, this message translates to:
  /// **'Manage savings goals'**
  String get manageGoals;

  /// No description provided for @allTime.
  ///
  /// In en, this message translates to:
  /// **'All time.'**
  String get allTime;

  /// No description provided for @toGo.
  ///
  /// In en, this message translates to:
  /// **'{amount} to go'**
  String toGo(String amount);

  /// No description provided for @reached.
  ///
  /// In en, this message translates to:
  /// **'Reached'**
  String get reached;

  /// No description provided for @extra.
  ///
  /// In en, this message translates to:
  /// **'{amount} extra'**
  String extra(String amount);

  /// No description provided for @targetPassed.
  ///
  /// In en, this message translates to:
  /// **'Target date {date} has passed.'**
  String targetPassed(String date);

  /// No description provided for @saveBy.
  ///
  /// In en, this message translates to:
  /// **'Save {amount} by {date}.'**
  String saveBy(String amount, String date);

  /// No description provided for @saveMonthlyBy.
  ///
  /// In en, this message translates to:
  /// **'Save {amount} a month to reach it by {date}.'**
  String saveMonthlyBy(String amount, String date);

  /// No description provided for @savingsGoalOf.
  ///
  /// In en, this message translates to:
  /// **'{name} savings goal'**
  String savingsGoalOf(String name);

  /// No description provided for @monthlyBudget.
  ///
  /// In en, this message translates to:
  /// **'Monthly budget'**
  String get monthlyBudget;

  /// No description provided for @editBudget.
  ///
  /// In en, this message translates to:
  /// **'Edit monthly budget'**
  String get editBudget;

  /// No description provided for @deleteBudget.
  ///
  /// In en, this message translates to:
  /// **'Delete budget'**
  String get deleteBudget;

  /// No description provided for @noBudget.
  ///
  /// In en, this message translates to:
  /// **'No budget for this month. Set one to see progress. Later months use it until you change it.'**
  String get noBudget;

  /// No description provided for @setBudget.
  ///
  /// In en, this message translates to:
  /// **'Set monthly budget'**
  String get setBudget;

  /// No description provided for @customBuckets.
  ///
  /// In en, this message translates to:
  /// **'This rule has custom buckets. The current editor supports Needs/Wants/Savings only and will not overwrite it.'**
  String get customBuckets;

  /// No description provided for @addIncome.
  ///
  /// In en, this message translates to:
  /// **'Add this month\'s income to see your limits. You can use a future date.'**
  String get addIncome;

  /// No description provided for @amountSpent.
  ///
  /// In en, this message translates to:
  /// **'{amount} spent'**
  String amountSpent(String amount);

  /// No description provided for @noSavingsTarget.
  ///
  /// In en, this message translates to:
  /// **'This budget has no savings target'**
  String get noSavingsTarget;

  /// No description provided for @recordIncome.
  ///
  /// In en, this message translates to:
  /// **'Record income to get a target'**
  String get recordIncome;

  /// No description provided for @zeroTarget.
  ///
  /// In en, this message translates to:
  /// **'The target is zero for this month'**
  String get zeroTarget;

  /// No description provided for @savedNoTarget.
  ///
  /// In en, this message translates to:
  /// **'{amount} saved · {reason}'**
  String savedNoTarget(String amount, String reason);

  /// No description provided for @savingsProgress.
  ///
  /// In en, this message translates to:
  /// **'Savings progress'**
  String get savingsProgress;

  /// No description provided for @deleteNamed.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String deleteNamed(String name);

  /// No description provided for @swipeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe left to delete. Tap to edit.'**
  String get swipeHint;

  /// No description provided for @dismissHint.
  ///
  /// In en, this message translates to:
  /// **'Dismiss hint'**
  String get dismissHint;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @automaticSavingsNote.
  ///
  /// In en, this message translates to:
  /// **'Automatic; edit source transactions to recalculate'**
  String get automaticSavingsNote;

  /// No description provided for @spendingOverview.
  ///
  /// In en, this message translates to:
  /// **'Spending overview'**
  String get spendingOverview;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @otherCategories.
  ///
  /// In en, this message translates to:
  /// **'Other: {count} categories. {names}'**
  String otherCategories(int count, String names);

  /// No description provided for @openStats.
  ///
  /// In en, this message translates to:
  /// **'{description}. Open Stats for the full breakdown.'**
  String openStats(String description);

  /// No description provided for @chartTotal.
  ///
  /// In en, this message translates to:
  /// **'Total expenses: {amount}. Category breakdown follows.'**
  String chartTotal(String amount);

  /// No description provided for @noExpensesMonth.
  ///
  /// In en, this message translates to:
  /// **'No expenses this month. Your category breakdown will appear here.'**
  String get noExpensesMonth;

  /// No description provided for @noExpensesPeriod.
  ///
  /// In en, this message translates to:
  /// **'No expenses in this period. Your category breakdown will appear here.'**
  String get noExpensesPeriod;

  /// No description provided for @expensesInPeriod.
  ///
  /// In en, this message translates to:
  /// **'Expenses in the selected period.'**
  String get expensesInPeriod;

  /// No description provided for @noPreviousExpenses.
  ///
  /// In en, this message translates to:
  /// **'No expenses recorded in the previous month to compare.'**
  String get noPreviousExpenses;

  /// No description provided for @timesPrevious.
  ///
  /// In en, this message translates to:
  /// **'{times}x the previous month.'**
  String timesPrevious(String times);

  /// No description provided for @unchanged.
  ///
  /// In en, this message translates to:
  /// **'Unchanged vs previous month.'**
  String get unchanged;

  /// No description provided for @spendingUp.
  ///
  /// In en, this message translates to:
  /// **'Up {percent}% vs previous month.'**
  String spendingUp(String percent);

  /// No description provided for @spendingDown.
  ///
  /// In en, this message translates to:
  /// **'Down {percent}% vs previous month.'**
  String spendingDown(String percent);

  /// No description provided for @totalExpenses.
  ///
  /// In en, this message translates to:
  /// **'Total expenses'**
  String get totalExpenses;

  /// No description provided for @runningTotal.
  ///
  /// In en, this message translates to:
  /// **'Running total'**
  String get runningTotal;

  /// No description provided for @trendTitle.
  ///
  /// In en, this message translates to:
  /// **'{frequency, select, day{Daily trend} week{Weekly trend} month{Monthly trend} other{Yearly trend}}'**
  String trendTitle(String frequency);

  /// No description provided for @trendEmpty.
  ///
  /// In en, this message translates to:
  /// **'Record {type, select, expense{an expense} income{income} savings{savings} other{a transaction}} to see your {frequency, select, day{daily} week{weekly} month{monthly} other{yearly}} trend.'**
  String trendEmpty(String type, String frequency);

  /// No description provided for @trendSemantics.
  ///
  /// In en, this message translates to:
  /// **'{frequency, select, day{Daily} week{Weekly} month{Monthly} other{Yearly}} {type, select, expense{expenses} income{income} savings{savings} other{expenses, income and savings}}'**
  String trendSemantics(String type, String frequency);

  /// No description provided for @statsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load statistics. Try again.'**
  String get statsLoadFailed;

  /// No description provided for @retryStats.
  ///
  /// In en, this message translates to:
  /// **'Retry statistics'**
  String get retryStats;

  /// No description provided for @expensesByCategory.
  ///
  /// In en, this message translates to:
  /// **'Expenses by category'**
  String get expensesByCategory;

  /// No description provided for @monthlySummary.
  ///
  /// In en, this message translates to:
  /// **'Monthly summary'**
  String get monthlySummary;

  /// No description provided for @periodSummary.
  ///
  /// In en, this message translates to:
  /// **'Period summary'**
  String get periodSummary;

  /// No description provided for @clearFiltersToAllocate.
  ///
  /// In en, this message translates to:
  /// **'Clear type, category and search filters to see what remains to allocate.'**
  String get clearFiltersToAllocate;

  /// No description provided for @periodTotalsExceeded.
  ///
  /// In en, this message translates to:
  /// **'Period totals exceed the supported range. Narrow your filters to calculate totals.'**
  String get periodTotalsExceeded;

  /// No description provided for @budgetMonthOnly.
  ///
  /// In en, this message translates to:
  /// **'Budget targets are available in Month view only.'**
  String get budgetMonthOnly;

  /// No description provided for @remainingToAllocate.
  ///
  /// In en, this message translates to:
  /// **'Remaining to allocate'**
  String get remainingToAllocate;

  /// No description provided for @filterAndSort.
  ///
  /// In en, this message translates to:
  /// **'Filter & sort'**
  String get filterAndSort;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @month.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get month;

  /// No description provided for @year.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get year;

  /// No description provided for @customRange.
  ///
  /// In en, this message translates to:
  /// **'Custom range'**
  String get customRange;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// No description provided for @newestFirst.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get newestFirst;

  /// No description provided for @oldestFirst.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get oldestFirst;

  /// No description provided for @type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @showArchived.
  ///
  /// In en, this message translates to:
  /// **'Show archived'**
  String get showArchived;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @categoriesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load categories. Try again.'**
  String get categoriesLoadFailed;

  /// No description provided for @retryCategories.
  ///
  /// In en, this message translates to:
  /// **'Retry categories'**
  String get retryCategories;

  /// No description provided for @noCategoriesForType.
  ///
  /// In en, this message translates to:
  /// **'No categories for this type.'**
  String get noCategoriesForType;

  /// No description provided for @countFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not count transactions. Try again.'**
  String get countFailed;

  /// No description provided for @retryCount.
  ///
  /// In en, this message translates to:
  /// **'Retry count'**
  String get retryCount;

  /// No description provided for @showTransactions.
  ///
  /// In en, this message translates to:
  /// **'Show transactions'**
  String get showTransactions;

  /// No description provided for @showCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 transaction} other{Show {count} transactions}}'**
  String showCount(int count);

  /// No description provided for @iconName.
  ///
  /// In en, this message translates to:
  /// **'{icon, select, grocery{grocery} restaurant{restaurant} coffee{coffee} fast_food{fast food} pizza{pizza} bakery{bakery} fruit{fruit} meat{meat} ice_cream{ice cream} beer{beer} wine{wine} lunch_box{lunch box} home{home} bolt{bolt} water{water} heating{heating} internet{internet} phone{phone} furniture{furniture} bed{bed} laundry{laundry} cleaning{cleaning} tools{tools} garden{garden} key{key} trash{trash} directions_car{directions car} bus{bus} train{train} taxi{taxi} bicycle{bicycle} motorcycle{motorcycle} scooter{scooter} fuel{fuel} parking{parking} car_repair{car repair} shopping_bag{shopping bag} clothes{clothes} shoes{shoes} handbag{handbag} jewelry{jewelry} glasses{glasses} headphones{headphones} camera{camera} gift{gift} package{package} health_and_safety{health and safety} fitness_center{fitness center} medicine{medicine} stethoscope{stethoscope} tooth{tooth} hospital{hospital} haircut{haircut} cosmetics{cosmetics} spa{spa} yoga{yoga} pets{pets} pet_food{pet food} baby{baby} toys{toys} family{family} heart{heart} wedding{wedding} birthday{birthday} charity{charity} movie{movie} subscriptions{subscriptions} television{television} music{music} games{games} books{books} sports{sports} swimming{swimming} art{art} knitting{knitting} ticket{ticket} party{party} camping{camping} flight{flight} hotel{hotel} beach{beach} suitcase{suitcase} map{map} passport{passport} work{work} school{school} office{office} computer{computer} pencil{pencil} calculator{calculator} newspaper{newspaper} category{category} payments{payments} piggy_bank{piggy bank} bank{bank} credit_card{credit card} coins{coins} investments{investments} tax{tax} insurance{insurance} other{icon}}'**
  String iconName(String icon);

  /// No description provided for @iconGroup.
  ///
  /// In en, this message translates to:
  /// **'{group, select, food{Food and drink} bills{Home and bills} transport{Transport} shopping{Shopping} health{Health and care} family{Family and pets} leisure{Leisure} travel{Travel} work{Work and education} money{Money and other} other{Other}}'**
  String iconGroup(String group);

  /// No description provided for @problemAmountAboveZeroOrEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero, or leave empty.'**
  String get problemAmountAboveZeroOrEmpty;

  /// No description provided for @archivedNameTaken.
  ///
  /// In en, this message translates to:
  /// **'An archived category has this name. Restore it or choose another name.'**
  String get archivedNameTaken;

  /// No description provided for @categoryNameTaken.
  ///
  /// In en, this message translates to:
  /// **'A category with this name already exists.'**
  String get categoryNameTaken;

  /// No description provided for @enterCategoryName.
  ///
  /// In en, this message translates to:
  /// **'Enter a category name.'**
  String get enterCategoryName;

  /// No description provided for @enterGoalOrClear.
  ///
  /// In en, this message translates to:
  /// **'Enter a goal amount, or clear the date.'**
  String get enterGoalOrClear;

  /// No description provided for @newCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get newCategory;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get editCategory;

  /// No description provided for @categoryHistoryNote.
  ///
  /// In en, this message translates to:
  /// **'Name, icon, and color changes also update how historical transactions appear. A category with history cannot change transaction type.'**
  String get categoryHistoryNote;

  /// No description provided for @categoryName.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get categoryName;

  /// No description provided for @transactionType.
  ///
  /// In en, this message translates to:
  /// **'Transaction type'**
  String get transactionType;

  /// No description provided for @targetDate.
  ///
  /// In en, this message translates to:
  /// **'Target date (optional)'**
  String get targetDate;

  /// No description provided for @budgetClass.
  ///
  /// In en, this message translates to:
  /// **'Budget classification'**
  String get budgetClass;

  /// No description provided for @color.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get color;

  /// No description provided for @icon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get icon;

  /// No description provided for @saveCategory.
  ///
  /// In en, this message translates to:
  /// **'Save category'**
  String get saveCategory;

  /// No description provided for @savingsGoalIn.
  ///
  /// In en, this message translates to:
  /// **'Savings goal ({code})'**
  String savingsGoalIn(String code);

  /// No description provided for @monthlyLimitIn.
  ///
  /// In en, this message translates to:
  /// **'Monthly limit ({code})'**
  String monthlyLimitIn(String code);

  /// No description provided for @colorValue.
  ///
  /// In en, this message translates to:
  /// **'Color {value}'**
  String colorValue(String value);

  /// No description provided for @saveCategoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save category: {reason}'**
  String saveCategoryFailed(String reason);

  /// No description provided for @checkSchedulesFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not check schedules: {reason}'**
  String checkSchedulesFailed(String reason);

  /// No description provided for @archiveCategoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not archive category: {reason}'**
  String archiveCategoryFailed(String reason);

  /// No description provided for @restoreCategoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore category: {reason}'**
  String restoreCategoryFailed(String reason);

  /// No description provided for @deleteCategoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete category: {reason}'**
  String deleteCategoryFailed(String reason);

  /// No description provided for @loadCategoriesFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load categories: {reason}'**
  String loadCategoriesFailed(String reason);

  /// No description provided for @checkReferencesFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not check category references: {reason}'**
  String checkReferencesFailed(String reason);

  /// No description provided for @archiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive \"{name}\"?'**
  String archiveTitle(String name);

  /// No description provided for @archiveMessage.
  ///
  /// In en, this message translates to:
  /// **'It will no longer appear when adding transactions. Existing transactions and budget totals will remain unchanged.'**
  String get archiveMessage;

  /// No description provided for @archiveSchedules.
  ///
  /// In en, this message translates to:
  /// **'Used by schedules: {names}. Their entries cannot post until you restore this category or choose another one for them.'**
  String archiveSchedules(String names);

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @deleteCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete category permanently?'**
  String get deleteCategoryTitle;

  /// No description provided for @deleteCategoryMessage.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete \"{name}\"? This cannot be undone.'**
  String deleteCategoryMessage(String name);

  /// No description provided for @deleteCategorySchedules.
  ///
  /// In en, this message translates to:
  /// **'Its completed schedules will also be deleted: {names}.'**
  String deleteCategorySchedules(String names);

  /// No description provided for @deleteCategoryRecords.
  ///
  /// In en, this message translates to:
  /// **'Previously deleted records linked to this category will also be permanently removed.'**
  String get deleteCategoryRecords;

  /// No description provided for @deletePermanently.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get deletePermanently;

  /// No description provided for @noCategories.
  ///
  /// In en, this message translates to:
  /// **'No categories yet.'**
  String get noCategories;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategory;

  /// No description provided for @archived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archived;

  /// No description provided for @editNamed.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String editNamed(String name);

  /// No description provided for @archiveNamed.
  ///
  /// In en, this message translates to:
  /// **'Archive {name}'**
  String archiveNamed(String name);

  /// No description provided for @restoreNamed.
  ///
  /// In en, this message translates to:
  /// **'Restore {name}'**
  String restoreNamed(String name);

  /// No description provided for @deleteNamedPermanently.
  ///
  /// In en, this message translates to:
  /// **'Delete {name} permanently'**
  String deleteNamedPermanently(String name);

  /// No description provided for @cannotDeleteCategory.
  ///
  /// In en, this message translates to:
  /// **'Transactions or unfinished schedules prevent permanent deletion'**
  String get cannotDeleteCategory;

  /// No description provided for @currencyName.
  ///
  /// In en, this message translates to:
  /// **'{code, select, ARS{Argentine peso} AUD{Australian dollar} BHD{Bahraini dinar} BRL{Brazilian real} CAD{Canadian dollar} CHF{Swiss franc} CLP{Chilean peso} CNY{Chinese yuan} COP{Colombian peso} EUR{Euro} GBP{British pound} INR{Indian rupee} JPY{Japanese yen} KRW{South Korean won} KWD{Kuwaiti dinar} MXN{Mexican peso} PEN{Peruvian sol} USD{US dollar} other{{code}}}'**
  String currencyName(String code);

  /// No description provided for @chooseCurrency.
  ///
  /// In en, this message translates to:
  /// **'Choose currency'**
  String get chooseCurrency;

  /// No description provided for @chooseCurrencyHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the currency for this profile.'**
  String get chooseCurrencyHint;

  /// No description provided for @searchCurrencies.
  ///
  /// In en, this message translates to:
  /// **'Search currencies'**
  String get searchCurrencies;

  /// No description provided for @currencySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Name, code, or country'**
  String get currencySearchHint;

  /// No description provided for @clearCurrencySearch.
  ///
  /// In en, this message translates to:
  /// **'Clear currency search'**
  String get clearCurrencySearch;

  /// No description provided for @popularCurrencies.
  ///
  /// In en, this message translates to:
  /// **'Popular currencies'**
  String get popularCurrencies;

  /// No description provided for @noMatchingCurrencies.
  ///
  /// In en, this message translates to:
  /// **'No matching currencies.'**
  String get noMatchingCurrencies;

  /// No description provided for @allCurrencies.
  ///
  /// In en, this message translates to:
  /// **'All currencies ({count})'**
  String allCurrencies(int count);

  /// No description provided for @matchingCurrencies.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} matching currencies}}'**
  String matchingCurrencies(int count);

  /// No description provided for @deleteProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete profile?'**
  String get deleteProfileTitle;

  /// No description provided for @deleteProfileMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\" and permanently erase all of its transactions, schedules, categories, and budgets from this device. This cannot be undone.'**
  String deleteProfileMessage(String name);

  /// No description provided for @deleteWord.
  ///
  /// In en, this message translates to:
  /// **'DELETE'**
  String get deleteWord;

  /// No description provided for @typeToConfirm.
  ///
  /// In en, this message translates to:
  /// **'Type {word} to confirm.'**
  String typeToConfirm(String word);

  /// No description provided for @confirmation.
  ///
  /// In en, this message translates to:
  /// **'Confirmation'**
  String get confirmation;

  /// No description provided for @totalOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Total exceeds supported range'**
  String get totalOutOfRange;

  /// No description provided for @activeProfile.
  ///
  /// In en, this message translates to:
  /// **'Active profile'**
  String get activeProfile;

  /// No description provided for @avatarNamed.
  ///
  /// In en, this message translates to:
  /// **'{name} avatar'**
  String avatarNamed(String name);

  /// No description provided for @enterProfileName.
  ///
  /// In en, this message translates to:
  /// **'Enter a profile name.'**
  String get enterProfileName;

  /// No description provided for @profileNameTaken.
  ///
  /// In en, this message translates to:
  /// **'A profile with this name already exists.'**
  String get profileNameTaken;

  /// No description provided for @createLocalProfile.
  ///
  /// In en, this message translates to:
  /// **'Create local profile'**
  String get createLocalProfile;

  /// No description provided for @closeProfileEditing.
  ///
  /// In en, this message translates to:
  /// **'Close profile editing'**
  String get closeProfileEditing;

  /// No description provided for @closeProfileCreation.
  ///
  /// In en, this message translates to:
  /// **'Close profile creation'**
  String get closeProfileCreation;

  /// No description provided for @chooseAvatar.
  ///
  /// In en, this message translates to:
  /// **'CHOOSE AVATAR'**
  String get chooseAvatar;

  /// No description provided for @profileName.
  ///
  /// In en, this message translates to:
  /// **'PROFILE NAME'**
  String get profileName;

  /// No description provided for @profileNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Personal'**
  String get profileNameHint;

  /// No description provided for @profileNameAvailable.
  ///
  /// In en, this message translates to:
  /// **'Profile name is available'**
  String get profileNameAvailable;

  /// No description provided for @profileCurrency.
  ///
  /// In en, this message translates to:
  /// **'PROFILE CURRENCY'**
  String get profileCurrency;

  /// No description provided for @currencyFixed.
  ///
  /// In en, this message translates to:
  /// **'Currency cannot be changed later.'**
  String get currencyFixed;

  /// No description provided for @verifyNamesFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load profiles to verify the name.'**
  String get verifyNamesFailed;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @example.
  ///
  /// In en, this message translates to:
  /// **'Example: {amount}'**
  String example(String amount);

  /// No description provided for @verifyNameFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not verify profile name: {reason}'**
  String verifyNameFailed(String reason);

  /// No description provided for @createProfileFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create profile: {reason}'**
  String createProfileFailed(String reason);

  /// No description provided for @updateProfileFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update profile: {reason}'**
  String updateProfileFailed(String reason);

  /// No description provided for @starterCategory.
  ///
  /// In en, this message translates to:
  /// **'{id, select, investments{Investments} retirement{Retirement} emergency_fund{Emergency fund} unused_money{Unused money} salary{Salary} other_income{Other income} housing{Housing} groceries{Groceries} transport{Transport} dining{Dining out} entertainment{Entertainment} other_expense{Other expense} other{{id}}}'**
  String starterCategory(String id);

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Llamita!'**
  String get welcome;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'A simple way to track your spending.'**
  String get tagline;

  /// No description provided for @featureClearTitle.
  ///
  /// In en, this message translates to:
  /// **'See your spending clearly'**
  String get featureClearTitle;

  /// No description provided for @featureClearText.
  ///
  /// In en, this message translates to:
  /// **'Income, expenses and budgets.'**
  String get featureClearText;

  /// No description provided for @featureLocalTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device'**
  String get featureLocalTitle;

  /// No description provided for @featureLocalText.
  ///
  /// In en, this message translates to:
  /// **'No account, no ads.'**
  String get featureLocalText;

  /// No description provided for @featureProfilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Separate profiles'**
  String get featureProfilesTitle;

  /// No description provided for @featureProfilesText.
  ///
  /// In en, this message translates to:
  /// **'A separate space for each budget.'**
  String get featureProfilesText;

  /// No description provided for @createFirstProfile.
  ///
  /// In en, this message translates to:
  /// **'Create your first profile'**
  String get createFirstProfile;

  /// No description provided for @statusDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get statusDue;

  /// No description provided for @statusUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get statusUpcoming;

  /// No description provided for @statusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get statusPaused;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statusCompleted;

  /// No description provided for @oneTime.
  ///
  /// In en, this message translates to:
  /// **'One-time'**
  String get oneTime;

  /// No description provided for @resumeScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Resume schedule?'**
  String get resumeScheduleTitle;

  /// No description provided for @stayPaused.
  ///
  /// In en, this message translates to:
  /// **'Stay paused'**
  String get stayPaused;

  /// No description provided for @skipMissed.
  ///
  /// In en, this message translates to:
  /// **'Skip missed'**
  String get skipMissed;

  /// No description provided for @postMissed.
  ///
  /// In en, this message translates to:
  /// **'Post missed'**
  String get postMissed;

  /// No description provided for @keepToConfirm.
  ///
  /// In en, this message translates to:
  /// **'Keep to confirm'**
  String get keepToConfirm;

  /// No description provided for @cancelScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel schedule?'**
  String get cancelScheduleTitle;

  /// No description provided for @cancelScheduleMessage.
  ///
  /// In en, this message translates to:
  /// **'Future entries will stop. Transactions already posted remain unchanged.'**
  String get cancelScheduleMessage;

  /// No description provided for @cancelSchedule.
  ///
  /// In en, this message translates to:
  /// **'Cancel schedule'**
  String get cancelSchedule;

  /// No description provided for @keepSchedule.
  ///
  /// In en, this message translates to:
  /// **'Keep schedule'**
  String get keepSchedule;

  /// No description provided for @processDue.
  ///
  /// In en, this message translates to:
  /// **'Process due schedules'**
  String get processDue;

  /// No description provided for @categoriesLoadRetry.
  ///
  /// In en, this message translates to:
  /// **'Could not load categories. Retry'**
  String get categoriesLoadRetry;

  /// No description provided for @schedulesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load schedules. Tap to retry.'**
  String get schedulesLoadFailed;

  /// No description provided for @addSchedule.
  ///
  /// In en, this message translates to:
  /// **'Add schedule'**
  String get addSchedule;

  /// No description provided for @plannedNote.
  ///
  /// In en, this message translates to:
  /// **'Planned entries count toward totals only after you confirm them. Automatic entries post when you open the app, or at midnight while it is open.'**
  String get plannedNote;

  /// No description provided for @noSchedules.
  ///
  /// In en, this message translates to:
  /// **'No schedules yet.'**
  String get noSchedules;

  /// No description provided for @confirmOrSkipAll.
  ///
  /// In en, this message translates to:
  /// **'Confirm or skip all'**
  String get confirmOrSkipAll;

  /// No description provided for @automatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get automatic;

  /// No description provided for @categoryArchivedSchedule.
  ///
  /// In en, this message translates to:
  /// **'Category archived. Restore it or edit this schedule before posting.'**
  String get categoryArchivedSchedule;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @skipEntry.
  ///
  /// In en, this message translates to:
  /// **'Skip entry'**
  String get skipEntry;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @recurrence.
  ///
  /// In en, this message translates to:
  /// **'{unit, select, day{{count, plural, =1{Every day} other{Every {count} days}}} week{{count, plural, =1{Every week} other{Every {count} weeks}}} month{{count, plural, =1{Every month} other{Every {count} months}}} other{{count, plural, =1{Every year} other{Every {count} years}}}}'**
  String recurrence(String unit, int count);

  /// No description provided for @missedPost.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{\"{name}\" missed 1 entry before today. Post them now, or skip them? Skipped entries cannot be brought back.} other{\"{name}\" missed {count} entries before today. Post them now, or skip them? Skipped entries cannot be brought back.}}'**
  String missedPost(String name, int count);

  /// No description provided for @missedConfirm.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{\"{name}\" missed 1 entry before today. Keep them to confirm one by one, or skip them? Skipped entries cannot be brought back.} other{\"{name}\" missed {count} entries before today. Keep them to confirm one by one, or skip them? Skipped entries cannot be brought back.}}'**
  String missedConfirm(String name, int count);

  /// No description provided for @scheduleActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Schedule action failed: {reason}'**
  String scheduleActionFailed(String reason);

  /// No description provided for @dueOn.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String dueOn(String date);

  /// No description provided for @nextOn.
  ///
  /// In en, this message translates to:
  /// **'Next {date}'**
  String nextOn(String date);

  /// No description provided for @until.
  ///
  /// In en, this message translates to:
  /// **'Until {date}'**
  String until(String date);

  /// No description provided for @confirmNamed.
  ///
  /// In en, this message translates to:
  /// **'Confirm {name} entry'**
  String confirmNamed(String name);

  /// No description provided for @actionsFor.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String actionsFor(String name);

  /// No description provided for @intervalRange.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 1 to 999.'**
  String get intervalRange;

  /// No description provided for @hintFewer.
  ///
  /// In en, this message translates to:
  /// **'To post fewer, go back and choose a later first date.'**
  String get hintFewer;

  /// No description provided for @hintOneByOne.
  ///
  /// In en, this message translates to:
  /// **'To confirm them one by one, go back and turn off automatic posting.'**
  String get hintOneByOne;

  /// No description provided for @postPastTitle.
  ///
  /// In en, this message translates to:
  /// **'Post past entries?'**
  String get postPastTitle;

  /// No description provided for @goBack.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get goBack;

  /// No description provided for @saveAndPost.
  ///
  /// In en, this message translates to:
  /// **'Save and post'**
  String get saveAndPost;

  /// No description provided for @newSchedule.
  ///
  /// In en, this message translates to:
  /// **'New schedule'**
  String get newSchedule;

  /// No description provided for @editSchedule.
  ///
  /// In en, this message translates to:
  /// **'Edit schedule'**
  String get editSchedule;

  /// No description provided for @scheduleName.
  ///
  /// In en, this message translates to:
  /// **'Schedule name'**
  String get scheduleName;

  /// No description provided for @scheduleNameHint.
  ///
  /// In en, this message translates to:
  /// **'Salary, rent, subscription...'**
  String get scheduleNameHint;

  /// No description provided for @wholeNumbers.
  ///
  /// In en, this message translates to:
  /// **'Whole numbers only.'**
  String get wholeNumbers;

  /// No description provided for @automaticPosting.
  ///
  /// In en, this message translates to:
  /// **'Automatic posting'**
  String get automaticPosting;

  /// No description provided for @automaticPostingHint.
  ///
  /// In en, this message translates to:
  /// **'Off: confirm each due entry. On: post when the app opens or resumes, or at midnight while it is open.'**
  String get automaticPostingHint;

  /// No description provided for @repeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeat;

  /// No description provided for @daily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// No description provided for @yearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get yearly;

  /// No description provided for @intervalBounds.
  ///
  /// In en, this message translates to:
  /// **'1 to 999'**
  String get intervalBounds;

  /// No description provided for @firstDate.
  ///
  /// In en, this message translates to:
  /// **'First date'**
  String get firstDate;

  /// No description provided for @datesFixed.
  ///
  /// In en, this message translates to:
  /// **'First date and recurrence are fixed. Changes affect only unposted entries. Cancel and create a new schedule to change recurrence.'**
  String get datesFixed;

  /// No description provided for @endDate.
  ///
  /// In en, this message translates to:
  /// **'End date (optional)'**
  String get endDate;

  /// No description provided for @automaticNote.
  ///
  /// In en, this message translates to:
  /// **'Automatic entries post this exact amount for every missed date. You can change the amount when confirming an entry yourself. Resuming a paused schedule asks whether to skip missed dates.'**
  String get automaticNote;

  /// No description provided for @saveSchedule.
  ///
  /// In en, this message translates to:
  /// **'Save schedule'**
  String get saveSchedule;

  /// No description provided for @saveScheduleFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save schedule: {reason}'**
  String saveScheduleFailed(String reason);

  /// No description provided for @postPastMessage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Saving posts 1 entry of {amount} now, starting from {date}.} other{Saving posts {count} entries of {amount} now, starting from {date}.}}'**
  String postPastMessage(int count, String amount, String date);

  /// No description provided for @decimalHint.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Up to {count} decimal places.}}'**
  String decimalHint(int count);

  /// No description provided for @everyN.
  ///
  /// In en, this message translates to:
  /// **'{unit, select, day{Every N days} week{Every N weeks} month{Every N months} other{Every N years}}'**
  String everyN(String unit);

  /// No description provided for @confirmEntry.
  ///
  /// In en, this message translates to:
  /// **'Confirm entry'**
  String get confirmEntry;

  /// No description provided for @changesThisOnly.
  ///
  /// In en, this message translates to:
  /// **'Changes this entry only, not the schedule.'**
  String get changesThisOnly;

  /// No description provided for @posting.
  ///
  /// In en, this message translates to:
  /// **'Posting...'**
  String get posting;

  /// No description provided for @postEntry.
  ///
  /// In en, this message translates to:
  /// **'Post entry'**
  String get postEntry;

  /// No description provided for @skipping.
  ///
  /// In en, this message translates to:
  /// **'Skipping...'**
  String get skipping;

  /// No description provided for @skipEntryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not skip entry: {reason}'**
  String skipEntryFailed(String reason);

  /// No description provided for @postEntryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not post entry: {reason}'**
  String postEntryFailed(String reason);

  /// No description provided for @dueRetry.
  ///
  /// In en, this message translates to:
  /// **'Could not load due entries. Retry'**
  String get dueRetry;

  /// No description provided for @dueCount.
  ///
  /// In en, this message translates to:
  /// **'Due entries ({count})'**
  String dueCount(int count);

  /// No description provided for @viewAllSchedules.
  ///
  /// In en, this message translates to:
  /// **'View all schedules'**
  String get viewAllSchedules;

  /// No description provided for @skipEntriesFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not skip entries: {reason}'**
  String skipEntriesFailed(String reason);

  /// No description provided for @postEntriesFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not post entries: {reason}'**
  String postEntriesFailed(String reason);

  /// No description provided for @entriesSince.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Due {date}} other{{count} entries since {date}}}'**
  String entriesSince(int count, String date);

  /// No description provided for @archivedSkipOnly.
  ///
  /// In en, this message translates to:
  /// **'Category archived. It can only be skipped.'**
  String get archivedSkipOnly;

  /// No description provided for @dueEntries.
  ///
  /// In en, this message translates to:
  /// **'Due entries'**
  String get dueEntries;

  /// No description provided for @dueEntriesNote.
  ///
  /// In en, this message translates to:
  /// **'Entries post with their scheduled amounts and due dates. Untick any you want to change or leave for later. Skipped entries cannot be brought back.'**
  String get dueEntriesNote;

  /// No description provided for @skipCount.
  ///
  /// In en, this message translates to:
  /// **'Skip {count}'**
  String skipCount(int count);

  /// No description provided for @postCount.
  ///
  /// In en, this message translates to:
  /// **'Post {count}'**
  String postCount(int count);

  /// No description provided for @savingsNotUpdated.
  ///
  /// In en, this message translates to:
  /// **'Unused money savings for \"{profile}\" could not be updated. Check transaction amounts and try again.\n{reason}'**
  String savingsNotUpdated(String profile, String reason);

  /// No description provided for @retrySavings.
  ///
  /// In en, this message translates to:
  /// **'Retry savings'**
  String get retrySavings;

  /// No description provided for @postingNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Automatic transactions in \"{profile}\" need attention. Review your schedules to check categories and resolve posting issues.\n{reason}'**
  String postingNeedsAttention(String profile, String reason);

  /// No description provided for @reviewSchedules.
  ///
  /// In en, this message translates to:
  /// **'Review schedules'**
  String get reviewSchedules;

  /// No description provided for @allowNotifications.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications for this app in your phone\'s settings.'**
  String get allowNotifications;

  /// No description provided for @remindersFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change due reminders: {reason}'**
  String remindersFailed(String reason);

  /// No description provided for @dueReminders.
  ///
  /// In en, this message translates to:
  /// **'Due reminders'**
  String get dueReminders;

  /// No description provided for @dueRemindersHint.
  ///
  /// In en, this message translates to:
  /// **'At 9:00 on the day a planned transaction is due. Applies to all profiles.'**
  String get dueRemindersHint;

  /// No description provided for @saveBudgetFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save budget: {reason}'**
  String saveBudgetFailed(String reason);

  /// No description provided for @percentNote.
  ///
  /// In en, this message translates to:
  /// **'Percentages must total 100%. All savings transactions count toward the Savings target, separately from expenses.'**
  String get percentNote;

  /// No description provided for @usingBudgetFrom.
  ///
  /// In en, this message translates to:
  /// **'Using the budget from {from}. Changes apply from {to}.'**
  String usingBudgetFrom(String from, String to);

  /// No description provided for @saveBudget.
  ///
  /// In en, this message translates to:
  /// **'Save budget'**
  String get saveBudget;

  /// No description provided for @dueTodayOne.
  ///
  /// In en, this message translates to:
  /// **'{name} is due today'**
  String dueTodayOne(String name);

  /// No description provided for @dueTodayMany.
  ///
  /// In en, this message translates to:
  /// **'{count} entries due today'**
  String dueTodayMany(int count);

  /// No description provided for @dueTodayBody.
  ///
  /// In en, this message translates to:
  /// **'Open the app to confirm or skip it.'**
  String get dueTodayBody;

  /// No description provided for @dueChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Planned transactions that are due'**
  String get dueChannelDescription;

  /// No description provided for @updateRemindersFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update due reminders: {reason}'**
  String updateRemindersFailed(String reason);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
