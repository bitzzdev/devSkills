# Bitzzdev rules

These rules are mandatory for every agent and subagent working on repositories owned by `bitzzdev`. They are binding instructions, not guidance.

## Documentation tracking

`PROGRESS.md`, `CURRENT_ISSUES.md`, `CHANGELOG.md`, `README.md`, and every file in `docs/` are checked against every code, configuration, CI, dependency, or documentation change. `docs/` is created if it does not exist. `PROGRESS.md`, `CURRENT_ISSUES.md`, `CHANGELOG.md`, `README.md`, and `docs/` are updated in the same commit as the change. Every `PLAN.md` entry holds a documentation checklist marking every affected file `updated` or `unaffected: <reason>`. An unmarked file blocks the push.

New rules are checked for on every prompt input. When a new rule is added, it is read in full before any further action and applied immediately.

## CI/CD watch and promote

Changes are pushed to `dev` first. Dev CI is watched for every pushed revision until it is green for the exact SHA. When CI is green, the source is promoted to `pre-prod` on all remotes through the manual workflow. Promotion stops at `pre-prod`. Production receives no push without explicit human verification and approval of the exact `pre-prod` revision. A red, pending, skipped, cancelled, or missing CI run counts as not green, and such a revision is never promoted.

## Diversion fixes without forcing

Diverged remote branches are fetched and integrated locally by fast-forward or merge. Source trees are verified as matching. Only forward-moving revisions are pushed. History and existing branches are preserved. Shared history is never rewritten. Force-pushes are forbidden. `--force` and `--mirror` are not used.

## Documentation always current

Documentation is written even if it does not exist. When `docs/` is missing, it is created. When `docs/` exists, it is updated. Every code change updates `docs/`, `CHANGELOG.md`, `README.md`, `PROGRESS.md`, and `CURRENT_ISSUES.md`. Every confirmed bug, regression, build failure, CI failure, or pending decision is recorded in `CURRENT_ISSUES.md` before the work addressing it is committed.
