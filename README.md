# Llamita

A local-first expense tracker for Android and iOS, built with Flutter. Data
is saved on the device in SQLite; there is no account, server, or network request.
The phone's own backups (Google or iCloud) may include the database.

- [Architecture](docs/architecture.md): code structure, schema, and the money,
  budget, savings, and schedule contracts.
- [Design system](design/vivid-flutter-color-palette-ui.md): colors,
  typography, spacing, and component rules.

## Features

- **Languages:** English and Spanish, following the phone unless you choose one
  in the Settings tab or on the welcome screen.
- **Profiles:** separate workspaces, each with an avatar and one of 18 currencies.
  The name and avatar can be edited; the currency is fixed after creation. The
  app opens on the last selected profile. Deleting a profile requires typing
  `DELETE` (`ELIMINAR` in Spanish) and permanently removes all its data.
- **Transactions:** income, expenses, and savings with a category, date, and
  optional notes. Tap to edit; swipe left to delete, with Undo. A new entry
  starts in the viewed month with your recent category, and Duplicate copies an
  existing one.
- **Search and filters:** search notes, categories, and amounts. Filter by month,
  year, or a custom range, and by type and category. Transactions and Stats
  share the same filters, and each active category and search shows as a
  removable chip. Stats also shows the type as one.
- **Home:** monthly totals, a category chart, and recent transactions.
- **Stats:** spending compared with the previous month, a category pie chart, a
  running-total trend of spending, income, savings or all three, and a summary of
  the selected period.
- **Budgets:** a monthly Needs/Wants/Savings split, 50/30/20 by default, with
  progress and overspending in the Month view of Stats. Each expense category
  counts as a need or a want; a budget stays in use until you change it.
  An expense category can also have an optional monthly limit: the Month view of
  Stats shows its progress, and saving an expense over it shows a note.
- **Savings:** savings transactions count toward the savings target. An optional
  setting records each month's unused money as savings after the month ends.
  An expense can be paid from savings: it stays out of the budget, and Home
  shows it apart from income spending, with the savings left.
- **Savings goals:** a savings category can have a goal and an optional target
  date. Stats shows the progress and, with a date, what to save each month.
- **Schedules:** one-time or repeating transactions, posted automatically when the
  app opens or resumes, and at midnight while it is open, or confirmed from Home or
  the Schedules page, one by one with an adjustable amount or all at once. Due
  entries can be skipped. Schedules can be paused,
  and missed dates can be skipped or kept when resuming.
- **Due reminders:** an optional switch in the Settings tab notifies at 9:00 on the
  day an entry you confirm yourself is due, for all profiles. Amounts are left out.
- **Categories:** 12 starter categories per profile, plus custom ones with
  a choice of 100 icons, grouped by theme, and 12 colors. Categories can be
  archived and restored; ones without transactions or unfinished schedules can be
  deleted.

Savings are records only: the app has no accounts or balances and moves no money.

Spreadsheet: "Export transactions" in the Settings tab saves all transactions of
the selected profile to a CSV file. "Import transactions" reads such a file back,
either adding its new rows or making the profile's transactions match it. The
file is written in the app's language, and either language is read. A CSV file is
not a backup.

Backup: "Back up data" in the Settings tab saves all profiles and settings to one unencrypted JSON
file. Restoring there lets you choose profiles: each one replaces its copy on the
device or is added, and other profiles stay. The welcome screen restores the whole
backup. A damaged profile is left out, and the others still restore. A backup
from a different data format version is rejected.

Not implemented: cloud sync, authentication,
subscriptions, shared editing, receipt scanning, bank integrations, account
transfers, and currency conversion.

## Interface theme

The app follows the device's light or dark setting until you change Dark mode in the
Settings tab, which also offers Sky (the default), Honey and Sage colors. Both apply
to all profiles.
Themes are in `lib/app/theme/app_theme.dart`, palettes in
`lib/app/theme/app_palette.dart` and shared colors in
`lib/app/theme/app_colors.dart`. Widgets use `Theme.of(context)` and the
`AppSemanticColors` extension, not hardcoded colors. The design system is the
source of truth for visual rules; propose palette changes separately instead of
changing its colors silently.

Category icons, profile avatars and bottom-bar icons are SVGs in
`assets/images`, drawn for this app. The llama mascot and its saving scene are
WebP images there, made from artwork generated for this app and kept in
`design/mascot`.

Nunito is bundled in `assets/fonts` with its SIL Open Font License, so text never
needs a network request.

## Development

```powershell
flutter pub get
dart run build_runner build
flutter analyze
flutter test
```

Run `build_runner` again after changing `lib/core/database/schema.drift`, and never
edit generated files.

Until public release, `schemaVersion` stays at 1 and the schema is edited directly,
without migrations. An existing database is not updated automatically: after a
schema change, clear the app's storage or reinstall it. Development data is
disposable, but never clear the normal database on startup.

Pressing F5 in VS Code first runs `tool/start_emulator.ps1`, which starts the
`Medium_Phone_API_37.0` emulator unless one is already running, and waits for it to
boot. Change the ID in the script if you recreate the emulator (`flutter emulators`
lists them).

The "Phone" launch entry skips the emulator and installs a release build with the
normal data on a USB phone. It names one phone by `deviceId`; change it to yours
from `flutter devices`.

### Debug data

`lib/main_dev.dart` runs the app on a separate database file, so it never touches the
normal data. Pick a "Debug" launch entry in VS Code, or run:

```powershell
flutter run -t lib/main_dev.dart --dart-define=DATA=data
```

| `DATA` | Result |
| --- | --- |
| `data` (default) | A "Personal" profile with 5 years and about 10,000 entries covering every feature, and an "Edge cases" profile with extreme dates, amounts, and names |
| `empty` | Welcome screen |

Both rebuild the debug data on every start and hot restart, which also updates it
after a schema change. Only hot reload keeps edits, so check persistence in the normal
app.

### Testing

Tests run against SQLite on the host. They do not replace on-device persistence and
lifecycle testing. Desktop is not a target, and web would need separate database
setup.

## Roadmap

Before public release:

- Schema versioning with snapshots and non-destructive migration tests.
- On-device persistence and lifecycle testing.

Ideas for later:

- **Local and free:** budget reminders and accessibility improvements.
- **Premium:** encrypted cloud backup and sync, shared households with roles, audit
  history, multiple budget scenarios, and richer trend reports.
- **Further out:** accounts and transfers, receipt attachments with
  explicit upload consent, multi-currency with dated exchange rates, and bank
  connections.

Trustworthy balances, recoverable storage, and tested sync come before automated
financial recommendations.
