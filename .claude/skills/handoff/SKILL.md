---
name: handoff
description: Save unfinished work to .claude/CURRENT_TASK.md before switching sessions or agents
disable-model-invocation: true
---

Update `.claude/CURRENT_TASK.md`. Read it once if it was not already read this session, and run
`git status --short`. Edit only the sections that changed; create the file if it is missing.

It is a short pointer for the next session, not a log. Limit: 40 lines, one or two lines per entry. Sections:

- **State:** Uncommitted work and its failed or unrun checks. Committed work counts as checked: drop it, and record no device checks.
- **Next Steps:** Approved immediate actions and blockers, or "None".
- **Backlog:** Deferred items and items waiting for approval.
- **Decisions:** Settled choices that still affect open items and are not in the code or docs.
- **Key Files:** Paths and symbols for the next task only.

Keep every open item unless it was resolved or the user removed it. Finish with a one-line summary.
