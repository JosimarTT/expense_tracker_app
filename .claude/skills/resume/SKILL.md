---
name: resume
description: Resume approved work from .claude/CURRENT_TASK.md in a fresh session
argument-hint: "[backlog item]"
disable-model-invocation: true
---

Read `.claude/CURRENT_TASK.md` once and run `git status --short`. An optional argument names the
backlog item to focus on. If the handoff is missing, say so and ask for a task; do not reconstruct one from history.

Briefly summarize the approved work, remaining items and blockers. Reconcile stale notes with the worktree and the
user's latest decisions.

Start from **Key Files**, reading only relevant sections. Search only when the pointers are missing or stale.

Proceed only with an approved **Next Steps** item; otherwise ask the user what to work on.
