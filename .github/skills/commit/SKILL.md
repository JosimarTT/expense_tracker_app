---
name: commit
description: Commit the current changes with a short message
argument-hint: "[what to include]"
disable-model-invocation: true
---

1. Run `git status --short` and review the diff, including untracked files.
2. Stage the files that belong to the change by name. Leave out unrelated changes and possible secrets, and mention
   what was left out. If the changes are clearly separate tasks, ask whether to split them.
3. Commit with a one-line message saying what changed: plain words, imperative, at most 60 characters, no body, no
   type prefix, no `Co-Authored-By` or other attribution line. If checks for the change failed or were not run, say so before committing.
4. Report the commit hash and message. Do not push or amend.

Good: `Add category filter to transactions`

Bad: `Refactor and enhance the transaction filtering architecture to improve usability and maintainability`
