# Current issues

This file tracks open issues, defects, and pending work for this workspace. It is read before
each substantive task and updated immediately when an issue is found, fixed, or deferred, so the
tracking stays in force mid-session. It mirrors the issues summary carried in `.progress.md`.

## Open

- The POSIX Codex installer fails with jq 1.6 because the hook filter uses the reserved word `label` as a parameter. Rename the parameter and verify personal-mode installation in CI with jq 1.6.

## Resolved

None tracked yet.

## Rules

- Record every confirmed bug, regression, build failure, CI failure, or pending decision here
  before committing the work that addresses it.
- State the issue, the affected file or component, and the required fix or next step.
- Move an item to Resolved once the fix is committed and verified (CI green for the exact SHA).
- Never put secrets, tokens, passwords, or private data in this file.
