# Expense Tracker

Agent instructions for this Flutter app: local-first, Android and iOS, Riverpod and Drift (SQLite).

## Workflow

- Start a non-trivial task in plan mode. Analyze first: the cause, and how existing code already solves it. Then
  propose the cause, the approach and the files to change. Change no files until the user approves the plan.
  Explain material tradeoffs.
- Exception: a trivial change needs no plan; make it directly and report it after. Trivial means a few lines in one
  file with no schema, model, behavior or instruction change and no file moves or deletions. When unsure, plan.
- Personal, single-maintainer project: use simple, focused solutions and existing patterns. No unrequested
  features, abstractions or compatibility code.
- Do not commit or push unless explicitly asked.
- After changing files, end the report with a one-line commit message in a code block: imperative, plain words, at
  most 60 characters, no prefix or attribution.
- One task per session. On unrelated work or context compaction, suggest `/handoff` and a fresh session.
- `.claude/CURRENT_TASK.md` (git-ignored) is the only handoff. Handoff notes are not approval.
- Search first and read only relevant sections. Filter test and build output to the summary and failures.
- Update the sections of the README and `docs/architecture.md` affected by a change. If they disagree with the code,
  trust the code and report it.

## Architecture

- Code lives in `lib/features/<feature>/{domain,data,presentation}`; shared code in `lib/core`. Add a layer only when
  it has real code.
- Domain is plain Dart: no Flutter, Riverpod or Drift imports. Presentation uses abstract repositories through
  providers; only `lib/app/providers.dart` constructs concrete ones.
- Riverpod providers are written by hand, without a generator.

## Data and money

- Store and calculate money as integer minor units; never parse or calculate it through `double`.
- Scope every finance query and provider by profile.
- Deleting a transaction keeps a tombstone, and local mutations update the revision and sync fields. Follow the
  existing repositories.
- Edit `lib/core/database/schema.drift`, never `*.g.dart`; regenerate with `dart run build_runner build`.
- Until public release, keep `schemaVersion` at 1 and edit the schema directly, without migrations. Tell the user
  when a schema change requires clearing the app's data.

## UI

- Before adding or editing widgets, read the relevant sections of `design/stitch/vivid-flutter-color-palette-ui.md`
  (list its headings first) and follow them.
- If a design rule is missing, ambiguous or conflicts with the request, ask the user before deciding. Do not invent
  rules or change the design document to justify an implementation.
- Use `Theme.of(context)` and `AppSemanticColors`, not hardcoded colors.

## Checks

- Add or update focused behavior tests with each code change. A test must fail when the change is reverted.
- Hard rule: nothing may hang. Run tests as `timeout 60 flutter test --timeout 30s`, with the output written to a log
  file, not piped through a filter. Allow longer only if the log shows tests still progressing, such as on a first build.
- On an emulator, limit each command to 1 minute, or 5 for a build or install. Before a deliberate wait, say why and how
  long.
- At a limit, stop the run and any processes it left behind (never the user's), tell the user, and find the cause.
- Iterate with `flutter test <path>`. Before completing code changes, run `flutter analyze`, `flutter test` and
  `flutter build apk --debug`. Report failures and checks not run.
- After a non-trivial code change, you may test it on an Android emulator, starting one if none is running. The
  `lib/main_dev.dart` data is disposable. Do not erase the normal build's (`lib/main.dart`) data. Leave the development
  build installed.
- Never hot reload or restart the user's running session. For trivial changes, the user runs the app.
