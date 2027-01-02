# Architecture

How Llamita is built, and the contracts that code changes must keep. For
features and setup, see the [README](../README.md). For visual rules, see the
[design system](../design/vivid-flutter-color-palette-ui.md).

SQLite is the source of truth, not a temporary cache. A future premium
subscription would add replication and collaboration; it would not make the UI
read a remote database.

## Technology decisions

| Concern | Choice | Rationale |
| --- | --- | --- |
| State and dependency injection | `flutter_riverpod` | Typed providers, scoped overrides for tests, asynchronous streams, no extra DI container. Providers are written by hand, without a generator. |
| Local SQL | `drift` + `drift_flutter` | SQLite with generated types, reactive queries, transactions, and migration tooling. |
| IDs | `uuid` v7 | Time-ordered, globally unique IDs generated on the device before saving. |
| Charts | `fl_chart` | Category pie chart and spending line chart. Budget and savings progress use Flutter progress indicators. |
| Images | `flutter_svg` | Renders the bundled category, avatar and navigation artwork; the llama mascot images are WebP. |
| Due reminders | `flutter_local_notifications` + `timezone` | Scheduled by the operating system, so nothing runs in the background. Times are passed as UTC instants. |
| Backup files | `file_picker` | The system's save and open dialogs, with no storage permission. |
| Formatting | `intl` + `material_ui` localizations | Amounts follow the device locale, or `en_US` when `intl` has no number data for its language; input accepts a comma or dot as the decimal and shows the locale's; typed Arabic, Persian, Devanagari, Bengali and Myanmar digits and the Arabic separators are read as their Latin forms; if the locale's grouping character is followed by more digits than the currency has decimals, it is dropped as grouping. With three decimals the grouping character is never a decimal. In English, dates and pickers use US order in the US region and day-first (`en_GB`) elsewhere; in Spanish they use `es`. Set in `lib/app/expense_tracker_app.dart`. |
| Translation | `gen-l10n` + `flutter_localizations` | English and Spanish, from the ARB files in `lib/core/l10n`. |
| Code generation | `drift_dev` + `build_runner` | Generates and statically checks database bindings. |

Do not add `sqflite` alongside Drift. The default `drift_flutter` opener manages
native SQLite and storage paths, so no direct `path_provider`, `path`, or
`sqlite3_flutter_libs` dependency is needed.

## Folder structure

```text
lib/
  main.dart             # ProviderScope and startup only
  main_dev.dart         # Development startup with a separate debug database
  app/                  # MaterialApp, theme, and providers.dart (composition root)
  core/
    database/           # schema.drift, connection, generated bindings
    dates/              # Month and calendar-day keys
    errors/             # Errors the user is told about, and their wording
    ids/                # UUIDv7 generation
    l10n/               # ARB files and the generated translations
    money/              # Currencies, exact parsing, formatting
  dev/                  # Debug data sets, used only by main_dev.dart
  features/
    backup/             # domain, data, presentation: export and restore
    budgets/            # domain, data, presentation
    dashboard/          # domain, presentation: the four tabs, charts, filters
    profiles/           # domain, data, presentation: profiles and categories
    savings/            # domain, data: automatic unused-money savings and goals
    schedules/          # domain, data, presentation
    settings/           # domain, data, presentation: theme, palette, language and due reminders
    transactions/       # domain, data, presentation
test/                   # Mirrors app, core, dev, and features
```

Add a feature layer only when it has real code. Avoid a pass-through use-case
class for every repository method; add one when a workflow grows beyond a single
repository operation.

### Dependency direction

```text
Presentation -> Domain <- Data -> SQLite
                    ^
              App composition
```

- Domain is plain Dart, with no Flutter, Riverpod, Drift, or backend imports.
- Presentation uses abstract repositories through providers. Only
  `lib/app/providers.dart` constructs the concrete ones.
- Database rows and sync flags stay in Data, not in widgets or domain entities.
- The database schema sits in Core because foreign keys cross features.
- Data repositories may call each other when one atomic operation needs both:
  posting a schedule saves a transaction, and saving or deleting a transaction
  recalculates unused-money savings.

Finance providers are keyed by profile, never global. UI code handles loading,
error, and data states explicitly. Repository failures propagate to callers, and
mutation UIs show actionable feedback instead of reporting success.

## Languages

- `app_en.arb` is the template and `app_es.arb` must hold the same messages.
  `flutter gen-l10n`, also run by a build, writes the Dart files beside them;
  they are committed and never edited.
- The app follows the first of the phone's languages that it speaks, else
  English, unless the user chooses one in Settings or on the welcome screen.
  Amounts follow the phone's region either way.
- Use `context.l10n` for every text the user sees, with whole sentences, and
  `appLocalizationsDelegates` in every `MaterialApp`, which holds the
  `material_ui` delegates and not Flutter's.
- Domain and Data have no text to show. An error the user can reach is a
  `UserError` from `lib/core/errors/user_error.dart`, worded by `errorMessage`;
  any other error reads as "Please try again.". `ArgumentError` and `StateError`
  are left for programming mistakes.
- Starter category names are saved in the language in use when the profile is
  created. They are the user's data from then on and are not renamed.

## Money, currency, and time

- `amount_minor` is a positive signed 64-bit integer. At scale 2, 12345 means
  123.45. The transaction type is a separate column, never a sign. Never parse or
  calculate money through `double`.
- Each profile has one currency code and minor-unit scale, chosen from the
  supported list in `lib/core/money/currency.dart` and fixed after creation.
  Conversion would need an explicit migration or workflow.
- `created_at`, `updated_at`, and other metadata are UTC Unix milliseconds.
  `occurred_at` is the financial date and time as the user saw it: local clock
  time encoded as if it were UTC, so an entry keeps its day when the timezone
  changes. Convert it only with `lib/core/database/wall_clock.dart`. The original
  instant is not kept, so entries sort by local clock time. Schedule dates are
  calendar dates stored as `YYYY-MM-DD` text; budget and savings months are
  `YYYY-MM`.
- Reporting periods are half-open: `[start, end)`. Boundaries are local
  calendar dates, encoded like `occurred_at` for queries. Budgets store only their
  month, so budgets and transactions stay in it when the timezone changes.

## Tables

Every finance table carries `profile_id`, and composite foreign keys prevent
references to another profile. Foreign keys are enabled when each connection
opens. Profile isolation is not authentication or encryption.

| Table | Key | Purpose |
| --- | --- | --- |
| `profiles` | `profile_id` | Local financial workspace: name, avatar, currency, scale, and the automatic savings setting with its first month. Not a login identity. |
| `categories` | `(profile_id, category_id)` | Income, expense, or savings classification, icon, color, Needs/Wants budget bucket, optional monthly limit, optional savings goal with its target date, and archive state. |
| `transactions` | `(profile_id, transaction_id)` | Type, category, positive amount, optional notes, and date. The category type must match. `savings_month` is set only on generated unused-money entries and is unique per profile. `paid_from_savings`, 0 or 1, is allowed on expenses only. Indexed by profile and date. |
| `budgets` | `(profile_id, budget_id)` | Named rule for one calendar month. |
| `budget_buckets` | `(profile_id, budget_id, bucket_id)` | Bucket labels and allocation percentages. |
| `transaction_schedules` | `(profile_id, schedule_id)` | Transaction template, recurrence, posting mode, paused state, and the index of the next occurrence. |
| `schedule_occurrences` | `(profile_id, schedule_id, occurrence_index)` | Log of posted and skipped occurrences. `transaction_id` is null for a skipped one. |
| `app_settings` | `settings_id` (always 1) | Device settings: the theme choice, color palette, language (null follows the phone) and due reminders switch shared by all profiles, and the last selected profile (cleared when that profile is deleted). No row means all defaults. |

### Change metadata

Every table except `schedule_occurrences` and `app_settings` includes:

- `created_at`, `updated_at`, and nullable `deleted_at`. For categories,
  `deleted_at` means archived; elsewhere it is a tombstone.
- `local_revision`, incremented on local mutations.
- `is_synced`, 0 or 1, default 0.

`is_synced = 0` means local-only or pending replication; it is not a premium
flag. `1` is reserved for a revision acknowledged by a future server. Local
mutations reset it to 0. Queries exclude deleted transactions, and explicitly
saving a deleted transaction restores it. Permanently deleting a profile or an
unused category physically removes its rows, including tombstones.

Generated IDs are UUIDv7 strings. They sort roughly by creation time, but order
within one millisecond is not guaranteed. Treat them as opaque keys and sort
records by their time fields.

## Categories

- Users create categories and pick one of the bundled icons, grouped by theme in
  `CategoryOptions.iconGroups`. A category stores its icon key, which is also the
  SVG's file name, so keys are never renamed or removed; updates may add more.
- Names, icons, and colors can change, which also changes how past transactions
  are displayed.
- Archiving hides a category from new entries and keeps its history; it can be
  restored. Permanent deletion is a separate action, allowed only when no active
  transaction or unfinished schedule uses the category. It also removes the
  category's completed schedules and their log.
- A category's type cannot change once a transaction or schedule references it.
- The category form rejects a name already used by another category of the same
  type, archived ones included, ignoring case and outer spaces. The database does
  not enforce it, and a category keeping its name can still be edited.
- "Unused money" is a system category reserved for automatic savings. It cannot
  be chosen for transactions or schedules, or deleted.

## Budgets

Buckets are rows rather than fixed Needs/Wants/Savings columns or opaque JSON, so
the domain supports any names and counts. Percentages use basis points:
5000/3000/2000 is 50/30/20. Percentages are whole numbers, so every value is a
multiple of 100.

- `BudgetRule` requires a total of exactly 10000 basis points, and unique
  buckets. SQL constrains single rows only and does **not** enforce the 100% total, so never bypass the domain with raw writes.
- The repository saves the budget and its buckets in one transaction,
  tombstones removed buckets, and validates through `BudgetRule` on read.
- A profile can have one active budget per month. A month without its own uses the
  latest earlier one with the standard buckets. This is resolved when shown, not
  stored. Unspent amounts do not roll over.
- Targets use the actual income of the period, including future-dated entries. Zero
  income means zero targets, and Stats then shows spending without limits.
- Largest-remainder rounding distributes every minor unit, with ties broken by
  bucket ID. Intermediate multiplication uses `BigInt`.
- Expenses count toward the Needs or Wants bucket set on their category. It is not
  copied into budgets, so changing it applies to every month, past ones included.
  All savings transactions count toward the bucket with
  the ID `savings`, not toward expenses. Expenses paid from savings are in the
  expense total but in no bucket.
- Totals outside the signed 64-bit range are reported instead of wrapping, and
  entries stay editable so the user can correct them.

The editor changes the three percentages only. In a month that uses an
earlier budget, it is prefilled from that one and saving stores a new budget for
the month; without one it starts at 50/30/20. The editor does not overwrite rules with custom
buckets. Stats deletes the budget in use, even when it was set in an earlier month:
months that used it go back to the budget before it, or to none. Transactions are
kept.

An expense category can have a monthly limit in minor units, independent of the
budget and its buckets. Like the bucket, it is stored on the category only, so it
applies to every month. Expenses paid from savings do not count against it. The
transaction form notes an expense that leaves its category over the limit;
posted schedule entries count but show no note.

## Savings

Savings is a transaction type beside income and expense. It records money set
aside; the app has no accounts or balances and moves no money.

An expense can be marked as paid from savings. It stays an expense in its
category, charts and totals, but the month's income does not pay for it:

- The remaining amount is
  `income - (expenses - paid from savings) - savings`. Stats shows it only
  without type, category or search filters.
- Savings left is all savings, automatic entries included, minus all expenses
  paid from savings, over every date. It can be negative, since only recorded
  savings are known. It is calculated, not stored.
- A month's savings and its savings target count money added; spending from
  savings does not reduce them.
- Schedules cannot be marked.

A savings category can have a goal in minor units and, only with a goal, a
target date. There is no separate goal record.

- A goal counts every active savings transaction in its category, over all dates,
  future ones included. Expenses paid from savings name no category of savings,
  so they do not lower a goal, and automatic entries belong to "Unused money",
  which cannot have one.
- With a target date, the monthly amount is the goal less what was saved before
  this month, divided by the calendar months from this one through the target
  month, rounded up and never more than what is still missing. A deposit this
  month therefore does not change it.
- Archiving the category or clearing the amount ends the goal; the entries stay.
- The rules are in `lib/features/savings/domain/savings_goal.dart`.

A profile can also save unused money automatically:

- Turning it on applies from the current month. Once a month has ended, its
  positive remaining amount becomes one savings transaction in the "Unused money"
  category, dated at the end of that month.
- Processing recalculates entries for finished months and tombstones an entry
  when nothing remains. It covers every month when the app opens or resumes, at
  midnight while it is open, and when the setting changes. Saving or deleting a transaction covers only the
  months it touched and the previous month, which may have just ended.
- Generated entries cannot be edited or deleted directly; edit the source
  transactions instead.
- Turning it off creates no new months, but existing entries are still
  recalculated.

## Schedules

A schedule posts a fixed amount once, or every 1 to 999 days, weeks, months, or
years, with an optional end date.

- Occurrences are calculated from the first date and an index, not from the
  previous occurrence. Monthly and yearly dates past the end of a month use its
  last day, so a schedule on the 31st returns to the 31st when it can.
- Automatic schedules post when the app opens or resumes, and at midnight while it
  is open (`lib/app/today_provider.dart`), never in the background.
  Every missed date is posted. Each schedule catches up in its own database
  transaction, so one failure neither half-posts that schedule nor blocks others;
  the app shows a banner for failures.
- Saving an automatic schedule that is not paused and has unposted dates before
  today asks first, stating how many entries will post.
- Other schedules wait for the user to confirm or skip each due entry, on Home or
  the Schedules page. Confirming can change the amount of that entry only. The call
  carries the expected occurrence index, so a stale confirmation cannot post the
  next occurrence.
- "Confirm or skip all" posts or skips every due date of the ticked planned
  schedules, each on its own date, in one database transaction with the same
  index check: any failure changes nothing.
- Posting creates a normal transaction, logs the occurrence, and advances the
  index atomically.
- Paused schedules post nothing. When dates before today were missed, resuming asks
  whether to skip them, logging each as skipped, or to catch up. An entry due today
  is always kept.
- Archiving a category warns about unfinished schedules that use it; they cannot
  post until it is restored or they get another category.
- The first date and recurrence are fixed after creation. Other edits affect only
  unposted entries. Canceling keeps posted transactions and cannot be undone.

### Due reminders

Off by default, with one switch for all profiles. It shows as off while the phone
blocks notifications.

- Only planned schedules that are not paused get reminders, at 9:00 local time on
  each future date; entries already overdue are not repeated.
- A profile's entries of one day share a notification. Amounts are never shown,
  and the profile is named only when there are several.
- The operating system holds the next 60 (iOS allows 64). The app replaces them
  all when it starts or resumes, when the day changes, and when schedules,
  profiles, the switch or the language change, which also clears reminders
  already shown. A change of the phone's language reaches them when the app is
  next opened.
- Tapping one opens Home on its profile; a page or form on top stays.
- Android delivery is inexact, to need no exact-alarm permission: a reminder can
  arrive up to about an hour late, or later while the phone is idle. After a time
  zone change the times are corrected at the next replacement.
- `lib/features/schedules/domain/due_reminder.dart` holds the rules,
  `data/local_reminder_notifications.dart` the plugin.

## Backup and restore

A backup is one unencrypted JSON file:
`{"app": "expense_tracker", "format_version": 5, "created_at": …, "tables": {…}}`.
`tables` holds every row of every table, tombstones and settings included, as
Drift's generated JSON. Amounts stay integers.

- A restore runs in one database transaction. The whole file is parsed first, and
  any failure leaves the existing data unchanged.
- A profile with an unreadable value, a row the database refuses (found by a
  rolled-back trial write) or a broken budget, schedule or month rule is damaged.
  It is never restored, not even in part; the other profiles still are. The whole
  file is refused if every profile is damaged or the damage belongs to none.
- From the Settings tab the user picks profiles. A picked profile whose ID is on
  the device is replaced, others are added, and everything else, settings
  included, stays. Versions of a profile are never merged.
- From the welcome screen the restore replaces all data and settings.
- Only the current `format_version` is accepted. Increase it after any schema
  change; a test pins the columns. Before public release older backups are simply
  rejected. After release, a version bump needs code that converts older files.
- After a restore the dashboard starts over: it drops transaction filters, opens
  Home, and posts due schedules.

## CSV export

The Settings tab exports every transaction of the selected profile, newest first,
as one CSV file
(`lib/features/transactions/domain/transaction_csv.dart`). CSV is for
spreadsheets and the import below; it is not a backup.

`Date, Time, Type, Category, Amount, Currency, Paid from savings, Notes, ID`

The column names, types and Yes/No are written in the app's language, from the
words in `lib/features/transactions/domain/csv_words.dart`. The import reads the
words of both languages. Category names are matched as written, so a file with
English names adds "Groceries" beside an existing "Supermercado".

- Date and time are `YYYY-MM-DD` and `HH:MM`, the local clock time shown in the
  app. Type is Income, Expense or Savings, and "Paid from savings" is Yes or No;
  in Spanish, Ingreso, Gasto or Ahorro, and Sí or No.
- Category is its current name. ID is the transaction ID, so an import can
  recognize rows already on the device.
- Amounts are positive, without a symbol or grouping.
- UTF-8 with a byte order mark and CRLF line ends. Where the device writes
  decimals with a comma, so do the amounts, and `;` separates the columns.
- A note or category name starting with `=`, `+`, `-` or `@`, or a full-width
  form of one, is written behind a tab so a spreadsheet does not run it as a
  formula. The import trims the tab off.

## CSV import

The Settings tab imports such a file into the selected profile, also after a
spreadsheet saved it again. The form shows the effect before anything is written.

- **Add** writes the rows whose ID the profile does not have, a deleted
  transaction included, which restores it. A row without an ID is new each time.
- **Replace** also changes the rows that differ and tombstones the transactions
  missing from the file. A row in the stored minute keeps its seconds. Budgets
  and schedules are not touched.
- All nine columns are required, in any order; others are ignored. Columns are
  split by `,` or `;`, whichever the header uses more.
- One unreadable row refuses the whole file, since Replace would take it for a
  removed one. The message names the first such spreadsheet row.
- Dates are `YYYY-MM-DD`, or day and month with the year last. One order must fit
  the whole file; when both do, the user chooses. Years are 1900 to 2199.
- Amounts have no grouping. With three decimals, a dot in a `;` file or a comma
  in a `,` file is refused, since it could mean thousands. The currency must be
  the profile's.
- Categories match by type and name, preferring the entry's own, then an active
  one. A missing one is created, and as Wants for an expense.
- "Unused money" rows are skipped. The app recalculates those entries afterwards.
- The import runs in one database transaction, so a failure changes nothing.

## Reporting

- Transactions and Stats share one `TransactionScope` per profile: dates (month,
  year, or a custom range), type, categories, search, and sort. Home has its
  own month picker. A view on the current month or year follows the date; a
  browsed one stays.
- Search matches notes, category names, and amounts. It ignores case, including
  accented letters, and accepts a comma or dot as the decimal separator.
  Amounts may also be typed in the local digits that amounts can show.
- Entries with the same date and time are ordered by when they were added, in
  the chosen sort direction.
- `TransactionFilter` drives both the list and the SQL aggregates. The list loads
  100 rows at a time. Home and budget progress load only the selected and previous
  months, not the whole history.
- Aggregates split amounts before summing and rebuild them as `BigInt`, so totals
  stay exact beyond 64 bits.
- The trend (spending, income, savings or all three) groups by day for ranges up
  to 31 days, by week up to 190 days, by month up to 10 years, and by year beyond
  that.
- Budget progress covers the full month and ignores filters.

## Premium evolution: replicate, do not swap away SQLite

Keep repository interfaces stable. Screens continue watching SQLite whether online
or offline. Before enabling cloud writes, add:

1. **Identity and tenancy:** authenticated users, tenants, server-side
   memberships and roles, and an explicit local-profile-to-tenant binding. Never
   assume a client-provided `profile_id` grants access, and do not repurpose it as
   a user ID.
2. **Transactional outbox:** record local mutations and durable operations
   atomically. The current dirty flag is a starting point, not a sync algorithm.
3. **Idempotent push and incremental pull:** operation IDs, per-tenant cursors,
   server revisions, retries with backoff, and atomic pull application. Mark a row
   synced only if the acknowledged revision still equals its local revision.
4. **Conflict handling:** server-version checks and an explicit policy. Do not use
   client wall-clock last-write-wins for financial data, and never merge two
   amounts by summing them.
5. **Deletion lifecycle:** propagate tombstones, retain them until acknowledged,
   then apply a documented retention policy.
6. **Entitlements and account lifecycle:** enforce premium features on the backend
   too. Subscription expiry disables replication, not access to local records.
   Handle sign-out, data retention, and account binding explicitly so a profile is
   never uploaded to the wrong account.

## Security before production

SQLite is not encrypted. Before production, evaluate encryption, secure key
storage, OS backup behavior, export consent, and safe telemetry. Never log
transaction notes, amounts, or account identifiers as diagnostic events.

OS backups are left at their platform defaults: Android Auto Backup and iOS
device backups can include the database. UI copy therefore says data is saved on
the device, not that it never leaves it.
