// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get language => 'Language';

  @override
  String get phoneLanguage => 'Phone language';

  @override
  String get problemProfileInactive =>
      'The selected profile is no longer active.';

  @override
  String get problemProfileMissing => 'The selected profile no longer exists.';

  @override
  String get problemCategoryInactive =>
      'The selected category is no longer active.';

  @override
  String get problemCategoryMissing => 'No category found.';

  @override
  String get problemCategoryTypeLocked =>
      'A category with history cannot change transaction type. Archive it and create a new category instead.';

  @override
  String get problemCategoryInUse =>
      'This category has transactions or unfinished schedules. Archive it instead.';

  @override
  String get problemUnusedMoneyManaged =>
      'Unused money is managed by automatic savings and cannot be changed.';

  @override
  String get problemUnusedMoneyRecalculated =>
      'Unused money savings are recalculated automatically. Edit the source transactions instead.';

  @override
  String get problemUnusedMoneyOutOfRange =>
      'Unused money exceeds the supported amount range.';

  @override
  String get problemTransactionMissing =>
      'No active transaction found in the selected profile.';

  @override
  String get problemAmountNotPositive => 'Enter an amount greater than zero.';

  @override
  String get problemAmountTooLarge => 'The amount is too large.';

  @override
  String get problemTotalsOutOfRange =>
      'Monthly totals exceed the supported range.';

  @override
  String get problemBudgetExists =>
      'This profile already has a budget for this month.';

  @override
  String get problemBudgetMissing =>
      'No active budget found in the selected profile.';

  @override
  String get problemPercentRange =>
      'Each percentage must be between 0% and 100%.';

  @override
  String get problemPercentWhole => 'Each percentage must be a whole number.';

  @override
  String get problemPercentTotal => 'Percentages must total exactly 100%.';

  @override
  String get problemChooseCategory => 'Choose an active category.';

  @override
  String get problemScheduleMissing => 'The schedule no longer exists.';

  @override
  String get problemScheduleUnusedMoney =>
      'Unused money is reserved for automatic month-end savings.';

  @override
  String get problemScheduleNeedsCategory =>
      'Choose an active profile and a matching active category.';

  @override
  String get problemScheduleCanceled =>
      'A canceled schedule cannot be restored.';

  @override
  String get problemScheduleDatesFixed =>
      'Create a new schedule to change its first date or recurrence.';

  @override
  String get problemScheduleAmountInterval =>
      'Enter a positive amount and an interval from 1 to 999.';

  @override
  String get problemScheduleEndBeforeStart =>
      'End date cannot be before the first date.';

  @override
  String get problemScheduleDateRange =>
      'Schedule dates must be between 1900 and 2200.';

  @override
  String get problemOccurrenceNotDue =>
      'This occurrence is not due or the schedule is paused.';

  @override
  String get problemOccurrenceProcessed =>
      'This occurrence was already processed. Refresh and try again.';

  @override
  String get problemFileTooLarge => 'This file is too large.';

  @override
  String get problemNotABackup => 'This file is not a Llamita backup.';

  @override
  String get problemDamagedBackup => 'This backup is damaged or incomplete.';

  @override
  String get problemIncompatibleBackup =>
      'This backup was made by an incompatible version of the app.';

  @override
  String get problemBackupNotWritten =>
      'The backup could not be written. Your data was not changed.';

  @override
  String get problemNotUtf8 =>
      'This file is not UTF-8 text. Save it as \"CSV UTF-8\" and try again.';

  @override
  String get problemCsvRepeatedId => 'This ID is used by an earlier row.';

  @override
  String get problemCsvType => 'The type must be Income, Expense or Savings.';

  @override
  String get problemCsvEmptyCategory => 'The category is empty.';

  @override
  String get problemCsvPaidValue => '\"Paid from savings\" must be Yes or No.';

  @override
  String get problemCsvPaidNotExpense =>
      'Only an expense can be paid from savings.';

  @override
  String get tryAgain => 'Please try again.';

  @override
  String decimalPlaces(int scale) {
    return 'Use a positive number with at most $scale decimal places.';
  }

  @override
  String csvMissingColumns(String columns) {
    return 'The file is missing these columns: $columns.';
  }

  @override
  String csvRow(int row, String problem) {
    return 'Row $row: $problem';
  }

  @override
  String csvMoreRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more rows have problems.',
      one: '1 more row has problems.',
    );
    return '$_temp0';
  }

  @override
  String get csvQuoteMisplaced => 'A quote is misplaced.';

  @override
  String get csvQuoteUnclosed => 'A quote is not closed.';

  @override
  String csvBadDate(String text) {
    return 'The date \"$text\" cannot be read. Use YYYY-MM-DD.';
  }

  @override
  String csvBadTime(String text) {
    return 'The time \"$text\" cannot be read. Use HH:MM.';
  }

  @override
  String csvBadCurrency(String code) {
    return 'The currency must be $code.';
  }

  @override
  String csvBadAmount(String text, int scale) {
    return 'The amount \"$text\" cannot be read. Use a number above zero without grouping, with at most $scale decimal places.';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get save => 'Save';

  @override
  String get saving => 'Saving...';

  @override
  String get retry => 'Retry';

  @override
  String get clearDate => 'Clear date';

  @override
  String get typeIncome => 'Income';

  @override
  String get typeExpense => 'Expense';

  @override
  String get typeSavings => 'Savings';

  @override
  String saveTransactionFailed(String reason) {
    return 'Could not save transaction: $reason';
  }

  @override
  String overLimit(String category, String amount) {
    return '$category is $amount over its monthly limit.';
  }

  @override
  String get paidFromSavings => 'Paid from savings';

  @override
  String savingsLeft(String amount) {
    return 'Savings left: $amount';
  }

  @override
  String get addTransaction => 'Add transaction';

  @override
  String get editTransaction => 'Edit transaction';

  @override
  String amountIn(String code) {
    return 'Amount ($code)';
  }

  @override
  String get category => 'Category';

  @override
  String get date => 'Date';

  @override
  String get notesOptional => 'Notes (optional)';

  @override
  String get transactionNotesHint => 'Add details about this transaction';

  @override
  String get duplicate => 'Duplicate';

  @override
  String importNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new.',
    );
    return '$_temp0';
  }

  @override
  String importKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The $count already on this device stay as they are.',
      one: 'The one already on this device stays as it is.',
    );
    return '$_temp0';
  }

  @override
  String importMatch(int added, int changed, int deleted) {
    return 'Match the file: $added added, $changed changed, $deleted deleted. Budgets and schedules stay.';
  }

  @override
  String importNewCategories(String names) {
    return 'New categories: $names. New expense categories count as Wants.';
  }

  @override
  String importWithoutId(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count rows without an ID will be added as new, again on every Add.',
      one: '1 row without an ID will be added as new, again on every Add.',
    );
    return '$_temp0';
  }

  @override
  String importUnusedMoney(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count \"Unused money\" rows skipped: the app calculates them.',
      one: '1 \"Unused money\" row skipped: the app calculates them.',
    );
    return '$_temp0';
  }

  @override
  String get importTitle => 'Import transactions';

  @override
  String importSummary(int count, String profile) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions for \"$profile\".',
      one: '1 transaction for \"$profile\".',
    );
    return '$_temp0';
  }

  @override
  String get dateOrder => 'Date order';

  @override
  String dayFirstExample(String text, String date) {
    return 'Day first: $text is $date';
  }

  @override
  String get dayFirst => 'Day first';

  @override
  String monthFirstExample(String text, String date) {
    return 'Month first: $text is $date';
  }

  @override
  String get monthFirst => 'Month first';

  @override
  String dateReadAs(String text, String date) {
    return '$text is read as $date.';
  }

  @override
  String get importAdd => 'Add';

  @override
  String get replace => 'Replace';

  @override
  String get importAction => 'Import';

  @override
  String get replaceOnDeviceTitle => 'Replace on this device?';

  @override
  String replaceOnDeviceMessage(String names) {
    return '$names will be replaced with the backup. This cannot be undone.';
  }

  @override
  String get backupRestored => 'Backup restored.';

  @override
  String backupRestoredWithout(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Backup restored without $names, which are damaged.',
      one: 'Backup restored without $names, which is damaged.',
    );
    return '$_temp0';
  }

  @override
  String restoreBackupFailed(String reason) {
    return 'Could not restore the backup: $reason';
  }

  @override
  String backUpFailed(String reason) {
    return 'Could not back up your data: $reason';
  }

  @override
  String exportFailed(String reason) {
    return 'Could not export the transactions: $reason';
  }

  @override
  String importFailed(String reason) {
    return 'Could not import the transactions: $reason';
  }

  @override
  String automaticSavingsFailed(String reason) {
    return 'Could not update automatic savings: $reason';
  }

  @override
  String deleteProfileFailed(String reason) {
    return 'Could not delete profile: $reason';
  }

  @override
  String appearanceFailed(String reason) {
    return 'Could not change the appearance: $reason';
  }

  @override
  String languageFailed(String reason) {
    return 'Could not change the language: $reason';
  }

  @override
  String get backupSaved => 'Backup saved.';

  @override
  String get nothingToExport => 'No transactions to export.';

  @override
  String exported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Exported $count transactions.',
      one: 'Exported 1 transaction.',
    );
    return '$_temp0';
  }

  @override
  String get replaceTransactionsTitle => 'Replace transactions?';

  @override
  String replaceTransactionsMessage(
    String profile,
    int added,
    int changed,
    int deleted,
  ) {
    return 'To match the file, \"$profile\" gets $added added, $changed changed and $deleted deleted. This cannot be undone.';
  }

  @override
  String importedAdded(int added) {
    return 'Imported: $added added.';
  }

  @override
  String importedAll(int added, int changed, int deleted) {
    return 'Imported: $added added, $changed changed, $deleted deleted.';
  }

  @override
  String get sectionBackup => 'Backup';

  @override
  String get backUpData => 'Back up data';

  @override
  String get savingEllipsis => 'Saving…';

  @override
  String get backUpHint =>
      'Save everything to a file. The file is not encrypted.';

  @override
  String get restoreBackup => 'Restore backup';

  @override
  String get restoring => 'Restoring…';

  @override
  String get restoreHint => 'Get your data back from a backup file.';

  @override
  String get sectionSpreadsheet => 'Spreadsheet';

  @override
  String get exportTransactions => 'Export transactions';

  @override
  String get exporting => 'Exporting…';

  @override
  String exportHint(String profile) {
    return 'Open \"$profile\" transactions in a spreadsheet.';
  }

  @override
  String get importing => 'Importing…';

  @override
  String importHint(String profile) {
    return 'Add or replace \"$profile\" transactions from a CSV file.';
  }

  @override
  String get damagedProfile => 'Damaged, cannot be restored';

  @override
  String replacesOnDevice(int count, String name, int device) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Replaces \"$name\" on this device\nDevice: $device · Backup: $count transactions',
      one:
          'Replaces \"$name\" on this device\nDevice: $device · Backup: 1 transaction',
    );
    return '$_temp0';
  }

  @override
  String addsProfile(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Adds a new profile · $count transactions',
      one: 'Adds a new profile · 1 transaction',
    );
    return '$_temp0';
  }

  @override
  String addsProfileSameName(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Adds a new profile with the same name · $count transactions',
      one: 'Adds a new profile with the same name · 1 transaction',
    );
    return '$_temp0';
  }

  @override
  String backupOf(String date) {
    return 'Backup of $date. Profiles you leave unticked stay as they are.';
  }

  @override
  String get restore => 'Restore';

  @override
  String get paletteSky => 'Sky';

  @override
  String get paletteHoney => 'Honey';

  @override
  String get paletteSage => 'Sage';

  @override
  String get darkMode => 'Dark mode';

  @override
  String get colorPalette => 'Color palette';

  @override
  String get sectionProfile => 'Profile';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get createProfile => 'Create profile';

  @override
  String get autoSaveTitle => 'Automatically save unused money';

  @override
  String get autoSaveHint =>
      'Starting this month, record any money left over as savings after month-end, while the app is open or when you next open it. No money is moved between accounts.';

  @override
  String get sectionManage => 'Manage';

  @override
  String get manageCategories => 'Manage categories';

  @override
  String get scheduledTransactions => 'Scheduled transactions';

  @override
  String get sectionApp => 'App';

  @override
  String get deleteProfile => 'Delete profile';

  @override
  String profileDeleted(String name) {
    return 'Profile \"$name\" was permanently deleted.';
  }

  @override
  String get tabHome => 'Home';

  @override
  String get tabTransactions => 'Transactions';

  @override
  String get tabStats => 'Stats';

  @override
  String get tabSettings => 'Settings';

  @override
  String get backToMonths => 'Back to monthly view';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get previousYear => 'Previous year';

  @override
  String get nextMonth => 'Next month';

  @override
  String get nextYear => 'Next year';

  @override
  String get searchHint => 'Category, notes or amount';

  @override
  String get closeSearch => 'Close search';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get searchStats => 'Search statistics';

  @override
  String get searchTransactions => 'Search transactions';

  @override
  String get filterStats => 'Filter statistics';

  @override
  String get filterTransactions => 'Filter and sort transactions';

  @override
  String rememberProfileFailed(String reason) {
    return 'Could not remember the selected profile: $reason';
  }

  @override
  String restoreTransactionFailed(String reason) {
    return 'Could not restore transaction: $reason';
  }

  @override
  String deleteTransactionFailed(String reason) {
    return 'Could not delete transaction: $reason';
  }

  @override
  String deleteBudgetFailed(String reason) {
    return 'Could not delete budget: $reason';
  }

  @override
  String get profilesLoadFailed =>
      'Could not load local profiles. Your data has not been reset.';

  @override
  String get transactionDeleted => 'Transaction deleted.';

  @override
  String get undo => 'Undo';

  @override
  String get deleteBudgetTitle => 'Delete budget?';

  @override
  String deleteBudgetMessage(String month) {
    return 'Delete the budget set in $month? Months that use it go back to the budget before it, or to none. Your transactions are kept.';
  }

  @override
  String get profileLoadFailed => 'Could not load this profile. Try again.';

  @override
  String get totalsExceeded =>
      'Monthly totals exceed the supported range. Edit or delete an entry to calculate totals.';

  @override
  String get transactionsLoadFailed =>
      'Could not load transactions. Try again.';

  @override
  String get noFilterMatches => 'No transactions match your filters.';

  @override
  String get notFiltered => 'Not affected by filters';

  @override
  String get needs => 'Needs';

  @override
  String get wants => 'Wants';

  @override
  String removeFilter(String label) {
    return 'Remove $label filter';
  }

  @override
  String get clear => 'Clear';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String archivedName(String name) {
    return '$name (archived)';
  }

  @override
  String get categoryLimits => 'Category limits';

  @override
  String amountOver(String amount) {
    return '$amount over';
  }

  @override
  String amountLeft(String amount) {
    return '$amount left';
  }

  @override
  String amountOf(String amount, String total) {
    return '$amount of $total';
  }

  @override
  String spendingOf(String name) {
    return '$name spending';
  }

  @override
  String emptyMonth(String month) {
    return 'No transactions in $month!';
  }

  @override
  String get emptyHint =>
      'A fresh start for your money. Log your first coffee, grocery run, or paycheck to get started.';

  @override
  String get addFirstTransaction => 'Add first transaction';

  @override
  String get expenses => 'Expenses';

  @override
  String get incomeLabel => 'Income';

  @override
  String get savingsLabel => 'Savings';

  @override
  String fromIncomeAndSavings(String income, String savings) {
    return 'From income $income · From savings $savings';
  }

  @override
  String savedLeft(String amount) {
    return '$amount left';
  }

  @override
  String percentOfIncome(String percent) {
    return '$percent% of income';
  }

  @override
  String get recentTransactions => 'Recent transactions';

  @override
  String get viewAll => 'View all';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String daysAgo(int days) {
    return '$days days ago';
  }

  @override
  String get all => 'All';

  @override
  String get goalsLoadFailed => 'Could not load savings goals. Retry';

  @override
  String get savingsGoals => 'Savings goals';

  @override
  String get manage => 'Manage';

  @override
  String get manageGoals => 'Manage savings goals';

  @override
  String get allTime => 'All time.';

  @override
  String toGo(String amount) {
    return '$amount to go';
  }

  @override
  String get reached => 'Reached';

  @override
  String extra(String amount) {
    return '$amount extra';
  }

  @override
  String targetPassed(String date) {
    return 'Target date $date has passed.';
  }

  @override
  String saveBy(String amount, String date) {
    return 'Save $amount by $date.';
  }

  @override
  String saveMonthlyBy(String amount, String date) {
    return 'Save $amount a month to reach it by $date.';
  }

  @override
  String savingsGoalOf(String name) {
    return '$name savings goal';
  }

  @override
  String get monthlyBudget => 'Monthly budget';

  @override
  String get editBudget => 'Edit monthly budget';

  @override
  String get deleteBudget => 'Delete budget';

  @override
  String get noBudget =>
      'No budget for this month. Set one to see progress. Later months use it until you change it.';

  @override
  String get setBudget => 'Set monthly budget';

  @override
  String get customBuckets =>
      'This rule has custom buckets. The current editor supports Needs/Wants/Savings only and will not overwrite it.';

  @override
  String get addIncome =>
      'Add this month\'s income to see your limits. You can use a future date.';

  @override
  String amountSpent(String amount) {
    return '$amount spent';
  }

  @override
  String get noSavingsTarget => 'This budget has no savings target';

  @override
  String get recordIncome => 'Record income to get a target';

  @override
  String get zeroTarget => 'The target is zero for this month';

  @override
  String savedNoTarget(String amount, String reason) {
    return '$amount saved · $reason';
  }

  @override
  String get savingsProgress => 'Savings progress';

  @override
  String deleteNamed(String name) {
    return 'Delete $name';
  }

  @override
  String get swipeHint => 'Swipe left to delete. Tap to edit.';

  @override
  String get dismissHint => 'Dismiss hint';

  @override
  String get loadMore => 'Load more';

  @override
  String get automaticSavingsNote =>
      'Automatic; edit source transactions to recalculate';

  @override
  String get spendingOverview => 'Spending overview';

  @override
  String get other => 'Other';

  @override
  String otherCategories(int count, String names) {
    return 'Other: $count categories. $names';
  }

  @override
  String openStats(String description) {
    return '$description. Open Stats for the full breakdown.';
  }

  @override
  String chartTotal(String amount) {
    return 'Total expenses: $amount. Category breakdown follows.';
  }

  @override
  String get noExpensesMonth =>
      'No expenses this month. Your category breakdown will appear here.';

  @override
  String get noExpensesPeriod =>
      'No expenses in this period. Your category breakdown will appear here.';

  @override
  String get expensesInPeriod => 'Expenses in the selected period.';

  @override
  String get noPreviousExpenses =>
      'No expenses recorded in the previous month to compare.';

  @override
  String timesPrevious(String times) {
    return '${times}x the previous month.';
  }

  @override
  String get unchanged => 'Unchanged vs previous month.';

  @override
  String spendingUp(String percent) {
    return 'Up $percent% vs previous month.';
  }

  @override
  String spendingDown(String percent) {
    return 'Down $percent% vs previous month.';
  }

  @override
  String get totalExpenses => 'Total expenses';

  @override
  String get runningTotal => 'Running total';

  @override
  String trendTitle(String frequency) {
    String _temp0 = intl.Intl.selectLogic(frequency, {
      'day': 'Daily trend',
      'week': 'Weekly trend',
      'month': 'Monthly trend',
      'other': 'Yearly trend',
    });
    return '$_temp0';
  }

  @override
  String trendEmpty(String type, String frequency) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'expense': 'an expense',
      'income': 'income',
      'savings': 'savings',
      'other': 'a transaction',
    });
    String _temp1 = intl.Intl.selectLogic(frequency, {
      'day': 'daily',
      'week': 'weekly',
      'month': 'monthly',
      'other': 'yearly',
    });
    return 'Record $_temp0 to see your $_temp1 trend.';
  }

  @override
  String trendSemantics(String type, String frequency) {
    String _temp0 = intl.Intl.selectLogic(frequency, {
      'day': 'Daily',
      'week': 'Weekly',
      'month': 'Monthly',
      'other': 'Yearly',
    });
    String _temp1 = intl.Intl.selectLogic(type, {
      'expense': 'expenses',
      'income': 'income',
      'savings': 'savings',
      'other': 'expenses, income and savings',
    });
    return '$_temp0 $_temp1';
  }

  @override
  String get statsLoadFailed => 'Could not load statistics. Try again.';

  @override
  String get retryStats => 'Retry statistics';

  @override
  String get expensesByCategory => 'Expenses by category';

  @override
  String get monthlySummary => 'Monthly summary';

  @override
  String get periodSummary => 'Period summary';

  @override
  String get clearFiltersToAllocate =>
      'Clear type, category and search filters to see what remains to allocate.';

  @override
  String get periodTotalsExceeded =>
      'Period totals exceed the supported range. Narrow your filters to calculate totals.';

  @override
  String get budgetMonthOnly =>
      'Budget targets are available in Month view only.';

  @override
  String get remainingToAllocate => 'Remaining to allocate';

  @override
  String get filterAndSort => 'Filter & sort';

  @override
  String get reset => 'Reset';

  @override
  String get month => 'Month';

  @override
  String get year => 'Year';

  @override
  String get customRange => 'Custom range';

  @override
  String get sortBy => 'Sort by';

  @override
  String get newestFirst => 'Newest first';

  @override
  String get oldestFirst => 'Oldest first';

  @override
  String get type => 'Type';

  @override
  String get categories => 'Categories';

  @override
  String get showArchived => 'Show archived';

  @override
  String get selectAll => 'Select all';

  @override
  String get categoriesLoadFailed => 'Could not load categories. Try again.';

  @override
  String get retryCategories => 'Retry categories';

  @override
  String get noCategoriesForType => 'No categories for this type.';

  @override
  String get countFailed => 'Could not count transactions. Try again.';

  @override
  String get retryCount => 'Retry count';

  @override
  String get showTransactions => 'Show transactions';

  @override
  String showCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count transactions',
      one: 'Show 1 transaction',
    );
    return '$_temp0';
  }

  @override
  String iconName(String icon) {
    String _temp0 = intl.Intl.selectLogic(icon, {
      'grocery': 'grocery',
      'restaurant': 'restaurant',
      'coffee': 'coffee',
      'fast_food': 'fast food',
      'pizza': 'pizza',
      'bakery': 'bakery',
      'fruit': 'fruit',
      'meat': 'meat',
      'ice_cream': 'ice cream',
      'beer': 'beer',
      'wine': 'wine',
      'lunch_box': 'lunch box',
      'home': 'home',
      'bolt': 'bolt',
      'water': 'water',
      'heating': 'heating',
      'internet': 'internet',
      'phone': 'phone',
      'furniture': 'furniture',
      'bed': 'bed',
      'laundry': 'laundry',
      'cleaning': 'cleaning',
      'tools': 'tools',
      'garden': 'garden',
      'key': 'key',
      'trash': 'trash',
      'directions_car': 'directions car',
      'bus': 'bus',
      'train': 'train',
      'taxi': 'taxi',
      'bicycle': 'bicycle',
      'motorcycle': 'motorcycle',
      'scooter': 'scooter',
      'fuel': 'fuel',
      'parking': 'parking',
      'car_repair': 'car repair',
      'shopping_bag': 'shopping bag',
      'clothes': 'clothes',
      'shoes': 'shoes',
      'handbag': 'handbag',
      'jewelry': 'jewelry',
      'glasses': 'glasses',
      'headphones': 'headphones',
      'camera': 'camera',
      'gift': 'gift',
      'package': 'package',
      'health_and_safety': 'health and safety',
      'fitness_center': 'fitness center',
      'medicine': 'medicine',
      'stethoscope': 'stethoscope',
      'tooth': 'tooth',
      'hospital': 'hospital',
      'haircut': 'haircut',
      'cosmetics': 'cosmetics',
      'spa': 'spa',
      'yoga': 'yoga',
      'pets': 'pets',
      'pet_food': 'pet food',
      'baby': 'baby',
      'toys': 'toys',
      'family': 'family',
      'heart': 'heart',
      'wedding': 'wedding',
      'birthday': 'birthday',
      'charity': 'charity',
      'movie': 'movie',
      'subscriptions': 'subscriptions',
      'television': 'television',
      'music': 'music',
      'games': 'games',
      'books': 'books',
      'sports': 'sports',
      'swimming': 'swimming',
      'art': 'art',
      'knitting': 'knitting',
      'ticket': 'ticket',
      'party': 'party',
      'camping': 'camping',
      'flight': 'flight',
      'hotel': 'hotel',
      'beach': 'beach',
      'suitcase': 'suitcase',
      'map': 'map',
      'passport': 'passport',
      'work': 'work',
      'school': 'school',
      'office': 'office',
      'computer': 'computer',
      'pencil': 'pencil',
      'calculator': 'calculator',
      'newspaper': 'newspaper',
      'category': 'category',
      'payments': 'payments',
      'piggy_bank': 'piggy bank',
      'bank': 'bank',
      'credit_card': 'credit card',
      'coins': 'coins',
      'investments': 'investments',
      'tax': 'tax',
      'insurance': 'insurance',
      'other': 'icon',
    });
    return '$_temp0';
  }

  @override
  String iconGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'food': 'Food and drink',
      'bills': 'Home and bills',
      'transport': 'Transport',
      'shopping': 'Shopping',
      'health': 'Health and care',
      'family': 'Family and pets',
      'leisure': 'Leisure',
      'travel': 'Travel',
      'work': 'Work and education',
      'money': 'Money and other',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String get problemAmountAboveZeroOrEmpty =>
      'Enter an amount above zero, or leave empty.';

  @override
  String get archivedNameTaken =>
      'An archived category has this name. Restore it or choose another name.';

  @override
  String get categoryNameTaken => 'A category with this name already exists.';

  @override
  String get enterCategoryName => 'Enter a category name.';

  @override
  String get enterGoalOrClear => 'Enter a goal amount, or clear the date.';

  @override
  String get newCategory => 'New category';

  @override
  String get editCategory => 'Edit category';

  @override
  String get categoryHistoryNote =>
      'Name, icon, and color changes also update how historical transactions appear. A category with history cannot change transaction type.';

  @override
  String get categoryName => 'Category name';

  @override
  String get transactionType => 'Transaction type';

  @override
  String get targetDate => 'Target date (optional)';

  @override
  String get budgetClass => 'Budget classification';

  @override
  String get color => 'Color';

  @override
  String get icon => 'Icon';

  @override
  String get saveCategory => 'Save category';

  @override
  String savingsGoalIn(String code) {
    return 'Savings goal ($code)';
  }

  @override
  String monthlyLimitIn(String code) {
    return 'Monthly limit ($code)';
  }

  @override
  String colorValue(String value) {
    return 'Color $value';
  }

  @override
  String saveCategoryFailed(String reason) {
    return 'Could not save category: $reason';
  }

  @override
  String checkSchedulesFailed(String reason) {
    return 'Could not check schedules: $reason';
  }

  @override
  String archiveCategoryFailed(String reason) {
    return 'Could not archive category: $reason';
  }

  @override
  String restoreCategoryFailed(String reason) {
    return 'Could not restore category: $reason';
  }

  @override
  String deleteCategoryFailed(String reason) {
    return 'Could not delete category: $reason';
  }

  @override
  String loadCategoriesFailed(String reason) {
    return 'Could not load categories: $reason';
  }

  @override
  String checkReferencesFailed(String reason) {
    return 'Could not check category references: $reason';
  }

  @override
  String archiveTitle(String name) {
    return 'Archive \"$name\"?';
  }

  @override
  String get archiveMessage =>
      'It will no longer appear when adding transactions. Existing transactions and budget totals will remain unchanged.';

  @override
  String archiveSchedules(String names) {
    return 'Used by schedules: $names. Their entries cannot post until you restore this category or choose another one for them.';
  }

  @override
  String get archive => 'Archive';

  @override
  String get deleteCategoryTitle => 'Delete category permanently?';

  @override
  String deleteCategoryMessage(String name) {
    return 'Permanently delete \"$name\"? This cannot be undone.';
  }

  @override
  String deleteCategorySchedules(String names) {
    return 'Its completed schedules will also be deleted: $names.';
  }

  @override
  String get deleteCategoryRecords =>
      'Previously deleted records linked to this category will also be permanently removed.';

  @override
  String get deletePermanently => 'Delete permanently';

  @override
  String get noCategories => 'No categories yet.';

  @override
  String get addCategory => 'Add category';

  @override
  String get archived => 'Archived';

  @override
  String editNamed(String name) {
    return 'Edit $name';
  }

  @override
  String archiveNamed(String name) {
    return 'Archive $name';
  }

  @override
  String restoreNamed(String name) {
    return 'Restore $name';
  }

  @override
  String deleteNamedPermanently(String name) {
    return 'Delete $name permanently';
  }

  @override
  String get cannotDeleteCategory =>
      'Transactions or unfinished schedules prevent permanent deletion';

  @override
  String currencyName(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'ARS': 'Argentine peso',
      'AUD': 'Australian dollar',
      'BHD': 'Bahraini dinar',
      'BRL': 'Brazilian real',
      'CAD': 'Canadian dollar',
      'CHF': 'Swiss franc',
      'CLP': 'Chilean peso',
      'CNY': 'Chinese yuan',
      'COP': 'Colombian peso',
      'EUR': 'Euro',
      'GBP': 'British pound',
      'INR': 'Indian rupee',
      'JPY': 'Japanese yen',
      'KRW': 'South Korean won',
      'KWD': 'Kuwaiti dinar',
      'MXN': 'Mexican peso',
      'PEN': 'Peruvian sol',
      'USD': 'US dollar',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String get chooseCurrency => 'Choose currency';

  @override
  String get chooseCurrencyHint => 'Choose the currency for this profile.';

  @override
  String get searchCurrencies => 'Search currencies';

  @override
  String get currencySearchHint => 'Name, code, or country';

  @override
  String get clearCurrencySearch => 'Clear currency search';

  @override
  String get popularCurrencies => 'Popular currencies';

  @override
  String get noMatchingCurrencies => 'No matching currencies.';

  @override
  String allCurrencies(int count) {
    return 'All currencies ($count)';
  }

  @override
  String matchingCurrencies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matching currencies',
    );
    return '$_temp0';
  }

  @override
  String get deleteProfileTitle => 'Permanently delete profile?';

  @override
  String deleteProfileMessage(String name) {
    return 'Delete \"$name\" and permanently erase all of its transactions, schedules, categories, and budgets from this device. This cannot be undone.';
  }

  @override
  String get deleteWord => 'DELETE';

  @override
  String typeToConfirm(String word) {
    return 'Type $word to confirm.';
  }

  @override
  String get confirmation => 'Confirmation';

  @override
  String get totalOutOfRange => 'Total exceeds supported range';

  @override
  String get activeProfile => 'Active profile';

  @override
  String avatarNamed(String name) {
    return '$name avatar';
  }

  @override
  String get enterProfileName => 'Enter a profile name.';

  @override
  String get profileNameTaken => 'A profile with this name already exists.';

  @override
  String get createLocalProfile => 'Create local profile';

  @override
  String get closeProfileEditing => 'Close profile editing';

  @override
  String get closeProfileCreation => 'Close profile creation';

  @override
  String get chooseAvatar => 'CHOOSE AVATAR';

  @override
  String get profileName => 'PROFILE NAME';

  @override
  String get profileNameHint => 'e.g. Personal';

  @override
  String get profileNameAvailable => 'Profile name is available';

  @override
  String get profileCurrency => 'PROFILE CURRENCY';

  @override
  String get currencyFixed => 'Currency cannot be changed later.';

  @override
  String get verifyNamesFailed => 'Could not load profiles to verify the name.';

  @override
  String get create => 'Create';

  @override
  String example(String amount) {
    return 'Example: $amount';
  }

  @override
  String verifyNameFailed(String reason) {
    return 'Could not verify profile name: $reason';
  }

  @override
  String createProfileFailed(String reason) {
    return 'Could not create profile: $reason';
  }

  @override
  String updateProfileFailed(String reason) {
    return 'Could not update profile: $reason';
  }

  @override
  String starterCategory(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'investments': 'Investments',
      'retirement': 'Retirement',
      'emergency_fund': 'Emergency fund',
      'unused_money': 'Unused money',
      'salary': 'Salary',
      'other_income': 'Other income',
      'housing': 'Housing',
      'groceries': 'Groceries',
      'transport': 'Transport',
      'dining': 'Dining out',
      'entertainment': 'Entertainment',
      'other_expense': 'Other expense',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get welcome => 'Welcome to Llamita!';

  @override
  String get tagline => 'A simple way to track your spending.';

  @override
  String get featureClearTitle => 'See your spending clearly';

  @override
  String get featureClearText => 'Income, expenses and budgets.';

  @override
  String get featureLocalTitle => 'Saved on this device';

  @override
  String get featureLocalText => 'No account, no ads.';

  @override
  String get featureProfilesTitle => 'Separate profiles';

  @override
  String get featureProfilesText => 'A separate space for each budget.';

  @override
  String get createFirstProfile => 'Create your first profile';

  @override
  String get statusDue => 'Due';

  @override
  String get statusUpcoming => 'Upcoming';

  @override
  String get statusPaused => 'Paused';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get oneTime => 'One-time';

  @override
  String get resumeScheduleTitle => 'Resume schedule?';

  @override
  String get stayPaused => 'Stay paused';

  @override
  String get skipMissed => 'Skip missed';

  @override
  String get postMissed => 'Post missed';

  @override
  String get keepToConfirm => 'Keep to confirm';

  @override
  String get cancelScheduleTitle => 'Cancel schedule?';

  @override
  String get cancelScheduleMessage =>
      'Future entries will stop. Transactions already posted remain unchanged.';

  @override
  String get cancelSchedule => 'Cancel schedule';

  @override
  String get keepSchedule => 'Keep schedule';

  @override
  String get processDue => 'Process due schedules';

  @override
  String get categoriesLoadRetry => 'Could not load categories. Retry';

  @override
  String get schedulesLoadFailed => 'Could not load schedules. Tap to retry.';

  @override
  String get addSchedule => 'Add schedule';

  @override
  String get plannedNote =>
      'Planned entries count toward totals only after you confirm them. Automatic entries post when you open the app, or at midnight while it is open.';

  @override
  String get noSchedules => 'No schedules yet.';

  @override
  String get confirmOrSkipAll => 'Confirm or skip all';

  @override
  String get automatic => 'Automatic';

  @override
  String get categoryArchivedSchedule =>
      'Category archived. Restore it or edit this schedule before posting.';

  @override
  String get confirm => 'Confirm';

  @override
  String get skipEntry => 'Skip entry';

  @override
  String get edit => 'Edit';

  @override
  String get resume => 'Resume';

  @override
  String get pause => 'Pause';

  @override
  String recurrence(String unit, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count days',
      one: 'Every day',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count weeks',
      one: 'Every week',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count months',
      one: 'Every month',
    );
    String _temp3 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count years',
      one: 'Every year',
    );
    String _temp4 = intl.Intl.selectLogic(unit, {
      'day': '$_temp0',
      'week': '$_temp1',
      'month': '$_temp2',
      'other': '$_temp3',
    });
    return '$_temp4';
  }

  @override
  String missedPost(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '\"$name\" missed $count entries before today. Post them now, or skip them? Skipped entries cannot be brought back.',
      one:
          '\"$name\" missed 1 entry before today. Post them now, or skip them? Skipped entries cannot be brought back.',
    );
    return '$_temp0';
  }

  @override
  String missedConfirm(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '\"$name\" missed $count entries before today. Keep them to confirm one by one, or skip them? Skipped entries cannot be brought back.',
      one:
          '\"$name\" missed 1 entry before today. Keep them to confirm one by one, or skip them? Skipped entries cannot be brought back.',
    );
    return '$_temp0';
  }

  @override
  String scheduleActionFailed(String reason) {
    return 'Schedule action failed: $reason';
  }

  @override
  String dueOn(String date) {
    return 'Due $date';
  }

  @override
  String nextOn(String date) {
    return 'Next $date';
  }

  @override
  String until(String date) {
    return 'Until $date';
  }

  @override
  String confirmNamed(String name) {
    return 'Confirm $name entry';
  }

  @override
  String actionsFor(String name) {
    return 'Actions for $name';
  }

  @override
  String get intervalRange => 'Enter a whole number from 1 to 999.';

  @override
  String get hintFewer =>
      'To post fewer, go back and choose a later first date.';

  @override
  String get hintOneByOne =>
      'To confirm them one by one, go back and turn off automatic posting.';

  @override
  String get postPastTitle => 'Post past entries?';

  @override
  String get goBack => 'Go back';

  @override
  String get saveAndPost => 'Save and post';

  @override
  String get newSchedule => 'New schedule';

  @override
  String get editSchedule => 'Edit schedule';

  @override
  String get scheduleName => 'Schedule name';

  @override
  String get scheduleNameHint => 'Salary, rent, subscription...';

  @override
  String get wholeNumbers => 'Whole numbers only.';

  @override
  String get automaticPosting => 'Automatic posting';

  @override
  String get automaticPostingHint =>
      'Off: confirm each due entry. On: post when the app opens or resumes, or at midnight while it is open.';

  @override
  String get repeat => 'Repeat';

  @override
  String get daily => 'Daily';

  @override
  String get weekly => 'Weekly';

  @override
  String get monthly => 'Monthly';

  @override
  String get yearly => 'Yearly';

  @override
  String get intervalBounds => '1 to 999';

  @override
  String get firstDate => 'First date';

  @override
  String get datesFixed =>
      'First date and recurrence are fixed. Changes affect only unposted entries. Cancel and create a new schedule to change recurrence.';

  @override
  String get endDate => 'End date (optional)';

  @override
  String get automaticNote =>
      'Automatic entries post this exact amount for every missed date. You can change the amount when confirming an entry yourself. Resuming a paused schedule asks whether to skip missed dates.';

  @override
  String get saveSchedule => 'Save schedule';

  @override
  String saveScheduleFailed(String reason) {
    return 'Could not save schedule: $reason';
  }

  @override
  String postPastMessage(int count, String amount, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Saving posts $count entries of $amount now, starting from $date.',
      one: 'Saving posts 1 entry of $amount now, starting from $date.',
    );
    return '$_temp0';
  }

  @override
  String decimalHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Up to $count decimal places.',
    );
    return '$_temp0';
  }

  @override
  String everyN(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'day': 'Every N days',
      'week': 'Every N weeks',
      'month': 'Every N months',
      'other': 'Every N years',
    });
    return '$_temp0';
  }

  @override
  String get confirmEntry => 'Confirm entry';

  @override
  String get changesThisOnly => 'Changes this entry only, not the schedule.';

  @override
  String get posting => 'Posting...';

  @override
  String get postEntry => 'Post entry';

  @override
  String get skipping => 'Skipping...';

  @override
  String skipEntryFailed(String reason) {
    return 'Could not skip entry: $reason';
  }

  @override
  String postEntryFailed(String reason) {
    return 'Could not post entry: $reason';
  }

  @override
  String get dueRetry => 'Could not load due entries. Retry';

  @override
  String dueCount(int count) {
    return 'Due entries ($count)';
  }

  @override
  String get viewAllSchedules => 'View all schedules';

  @override
  String skipEntriesFailed(String reason) {
    return 'Could not skip entries: $reason';
  }

  @override
  String postEntriesFailed(String reason) {
    return 'Could not post entries: $reason';
  }

  @override
  String entriesSince(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries since $date',
      one: 'Due $date',
    );
    return '$_temp0';
  }

  @override
  String get archivedSkipOnly => 'Category archived. It can only be skipped.';

  @override
  String get dueEntries => 'Due entries';

  @override
  String get dueEntriesNote =>
      'Entries post with their scheduled amounts and due dates. Untick any you want to change or leave for later. Skipped entries cannot be brought back.';

  @override
  String skipCount(int count) {
    return 'Skip $count';
  }

  @override
  String postCount(int count) {
    return 'Post $count';
  }

  @override
  String savingsNotUpdated(String profile, String reason) {
    return 'Unused money savings for \"$profile\" could not be updated. Check transaction amounts and try again.\n$reason';
  }

  @override
  String get retrySavings => 'Retry savings';

  @override
  String postingNeedsAttention(String profile, String reason) {
    return 'Automatic transactions in \"$profile\" need attention. Review your schedules to check categories and resolve posting issues.\n$reason';
  }

  @override
  String get reviewSchedules => 'Review schedules';

  @override
  String get allowNotifications =>
      'Allow notifications for this app in your phone\'s settings.';

  @override
  String remindersFailed(String reason) {
    return 'Could not change due reminders: $reason';
  }

  @override
  String get dueReminders => 'Due reminders';

  @override
  String get dueRemindersHint =>
      'At 9:00 on the day a planned transaction is due. Applies to all profiles.';

  @override
  String saveBudgetFailed(String reason) {
    return 'Could not save budget: $reason';
  }

  @override
  String get percentNote =>
      'Percentages must total 100%. All savings transactions count toward the Savings target, separately from expenses.';

  @override
  String usingBudgetFrom(String from, String to) {
    return 'Using the budget from $from. Changes apply from $to.';
  }

  @override
  String get saveBudget => 'Save budget';

  @override
  String dueTodayOne(String name) {
    return '$name is due today';
  }

  @override
  String dueTodayMany(int count) {
    return '$count entries due today';
  }

  @override
  String get dueTodayBody => 'Open the app to confirm or skip it.';

  @override
  String get dueChannelDescription => 'Planned transactions that are due';

  @override
  String updateRemindersFailed(String reason) {
    return 'Could not update due reminders: $reason';
  }
}
