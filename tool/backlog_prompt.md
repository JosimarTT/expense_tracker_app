Implement backlog item {{ID}} from `.claude/CURRENT_TASK.md`, unattended. Nobody will answer questions.

{{ITEM}}

Read the Decisions section of `.claude/CURRENT_TASK.md` too. Do only this item.

## Overrides of CLAUDE.md for this run

The user approved these. Everything else in CLAUDE.md applies.

- Do not plan and wait. Analyze, choose the option you would recommend, and implement it.
- Where a design rule is missing, ambiguous or conflicts with the item, choose the recommended option. You may
  update `design/vivid-flutter-color-palette-ui.md` for that choice.
- Where the item says to mock up or compare first, pick one option yourself. Save screenshots of the alternatives
  only if that is cheap.
- Commit when done: one commit, imperative subject of at most 60 characters, no attribution lines. Never push,
  amend or rewrite earlier commits.

## Permissions

You can edit project files and run `flutter`, `dart`, `adb` and local `git`. Other commands are denied. Do not work
around a denial; record what you could not do. Do not edit anything under `.claude/`: the runner removes the item
from the backlog.

## Emulator

If `adb devices` lists an emulator and the change is visible in the app, check it there with the `lib/main_dev.dart`
build: `flutter build apk --debug -t lib/main_dev.dart`, then `adb install -r`. Do not use `flutter run`, which does
not exit. Never uninstall the app or clear its data. Save screenshots as `review/{{ID}}-<what>.png`, with
`adb exec-out screencap -p`.

## Review entry

After committing, append this to `review/REVIEW.md`, which is git-ignored. Write for the maintainer, who has not
seen your session.

    ## {{ID}} - <title>

    - [ ] Validated
    - Commit: <hash> (undo: `git revert <hash>`)
    - Changed: <what is different for the app's user>
    - Decided for you: <each choice, the options rejected, and any design doc change>
    - Check: <numbered steps in the app, each with the expected result>
    - Screenshots: <files, or why there are none>
    - Not done or not verified: <including failed or unrun checks, or "nothing">
    - Data: <whether the app's data must be cleared>

## If you cannot finish

If checks fail and you cannot fix them, or the item cannot be done without harming data, do not commit. Explain why
in your final message and stop.
