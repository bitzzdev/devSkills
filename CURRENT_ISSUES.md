# Current issues

This file tracks open issues, defects, and pending work for this workspace. It is read before
each substantive task and updated immediately when an issue is found, fixed, or deferred, so the
tracking stays in force mid-session. It mirrors the issues summary carried in PROGRESS.md.

## Open

- Verification of the root credits migration is tracked in `PROGRESS.md`. The earlier provider and skill revision was successfully promoted. [Promotion run](https://github.com/bitzzdev/devSkills/actions/runs/53153055591)
- Live authenticated provider inference and the manual `codex exec` fallback were not exercised by the headless installer suite.
- Codex 0.180.0 skips the queued compact event for native subagents. The refresh is available in the primary session.
- Required reviewers on the GitHub `prod` environment have not been verified. This remains a production prerequisite.

## Resolved
- The installer and hook checks passed at `348a683`, including the quoted `CDPATH` assignments, Fish exact-value persistence, provider selection and credential-migration cases. The project overview was added. [Installer CI](https://github.com/bitzzdev/devSkills/actions/runs/53152468916)
- Declaration routing passed in CI and the inherited routing and fallback policy received a retrospective read-only review. This did not reproduce the original planning rounds or execute the fallback.
- GitLab sync completed for the exact `dev` revision using the configured workflow. [GitLab sync](https://github.com/bitzzdev/devSkills/actions/runs/53152468845)
- The compact-specific hook shares both prompt handlers. The installed command emitted identical rules in both cases in [CI](https://github.com/bitzzdev/devSkills/actions/runs/52812748071).
- The Sequential Thinking prompt hook now returns Codex continuation JSON through the stdio adapter. [CI](https://github.com/bitzzdev/devSkills/actions/runs/52803465432) verified replies from the real MCP server for both hook and ordinary calls.
- Template-first upgrades retain local-only settings and the repository key order. [CI](https://github.com/bitzzdev/devSkills/actions/runs/52802375558) verified key positions, TOML types, backups, and reinstall behavior after the [initial round-trip failure](https://github.com/bitzzdev/devSkills/actions/runs/52802141312).
- The installer no longer uses the App Server config read that [failed after the instruction keys were added](https://github.com/bitzzdev/devSkills/actions/runs/52798957395). A config-relative `model_instructions_file` passed on a custom `CODEX_HOME` in [CI](https://github.com/bitzzdev/devSkills/actions/runs/52800788351).
- Existing Codex configurations now receive template key updates. [CI](https://github.com/bitzzdev/devSkills/actions/runs/52796338472) verified preservation of local-only settings.
- Replaced CI steps that referenced retired scripts. Fixed the Codex install paths and verified both hooks in [GitHub Actions](https://github.com/bitzzdev/devSkills/actions/runs/52788891184).
- Removed post-write review hooks: MCP servers configured in `config.toml` instead of `hooks.json`; removed `config/personal.json`; personal skill markdown files defined in `flags/<name>.json` under `personal_skills`; added `config` array to flag JSON for writing content to specified files.

- `jq: error: syntax error, unexpected label` in `scripts/install-prompt-hooks.sh` because `label` is a jq reserved keyword. Renamed the parameter to `$hook_name` and verified personal-mode installation with jq 1.6.

- Added documentation and change-tracking rules to `rules/AGENTS.md` and `rules/bitzzdev.md`: keep `PROGRESS.md`, `CURRENT_ISSUES.md`, `CHANGELOG.md`, `docs/`, and `README.md` current with every code change, record issues before committing, and check for new rules on every prompt.

- Removed `cstate/` directory and renamed `.progress.md` to `PROGRESS.md` as a todo list of done, in-progress, and future work.

- Added bitzzdev rule to fix branch diversions across remotes without force-pushing: fetch, integrate locally, verify source trees match, then push only a forward-moving revision.

- Created universal devskills CLI (`scripts/devskills`): self-installs, persists last-used flags, auto-refreshes from GitHub, runs installer with saved/default flags, no push or promote.

- Fixed `scripts/validate.sh` byte limit so CI passes with documentation rules.

- Merged GitLab dev lineage into local dev without force-pushing; pushed merge to both GitHub and GitLab dev (fast-forwards).

- Promoted dev commits to pre-prod on both GitHub and GitLab.

- Codex `--personal` UserPromptSubmit hook prints both AGENTS.md and bitzdev.md personal rules; idempotent across `--personal` / non-`--personal` runs.

- Added branch and promotion automation rules to `rules/AGENTS.md` and `rules/bitzzdev.md`: watch dev CI until green for the exact SHA, promote to pre-prod without human confirmation, human verification only before prod.

- Added documentation-always-current rule to `rules/AGENTS.md` and `rules/bitzzdev.md`: document everything; create docs/ if missing; on every code change update docs/, CHANGELOG.md, README.md, PROGRESS.md, and CURRENT_ISSUES.md.

- Added `npm install -g` of MCP servers to install.sh when `--personal`/`--bitzzdev` is passed; fixed package name to `server-sequential-thinking`.

- Added dynamic flag system: every JSON in `flags/` defines an installer flag `--<name>`.

- `--bitzzdev` installs MCP servers globally, writes bitzzdev.md (and custom md paths in `personal_skills`) as AGENTS.md content in config.toml `developer_instructions`, adds MCP config to config.toml.

- Resolved MCP binary paths dynamically via `command -v` in config writing so binaries work across devices (e.g. `/usr/bin/mcp-server-filesystem`).

- `MCP error -32602: Tool think not found` fixed: sequentialthinking thinking hook now uses `tool: "sequentialthinking"` with input `{"thought":"${prompt}"}` on UserPromptSubmit; stale `tool: "think"` entry removed.

## Rules

- Record every confirmed bug, regression, build failure, CI failure, or pending decision here
  before committing the work that addresses it.
- State the issue, the affected file or component, and the required fix or next step.
- Move an item to Resolved once the fix is committed and verified (CI green for the exact SHA).
- Never put secrets, tokens, passwords, or private data in this file.
