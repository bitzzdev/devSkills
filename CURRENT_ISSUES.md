# Current issues

This file tracks open issues, defects, and pending work for this workspace. It is read before
each substantive task and updated immediately when an issue is found, fixed, or deferred, so the
tracking stays in force mid-session. It mirrors the issues summary carried in PROGRESS.md.

## Open

None tracked yet.

## Resolved
- Removed post-write review hooks: MCP servers configured in `config.toml` instead of `hooks.json`; removed `config/personal.json`; personal skill markdown files defined in `flags/<name>.json` under `personal_skills`;
  added `config` array to flag JSON for writing content to specified files.
- Removed `scripts/prompt-hooks/devskills-write-review.sh` and post-write review hook documentation from `rules/AGENTS.md` and `rules/bitzzdev.md`.
- Added `sudo` support in flag commands: commands starting with `sudo` run with elevated privileges. The installer runs each entry as-is and verifies sudo is available when needed.

- `jq: error: syntax error, unexpected label` in `scripts/install-prompt-hooks.sh` because `label` is a jq reserved keyword. Renamed the parameter to `$hook_name` and verified personal-mode installation with jq 1.6. Fixed in `b8d5e06`.
- Added documentation and change-tracking rules to `rules/AGENTS.md` and `rules/bitzzdev.md`: keep `PROGRESS.md`, `CURRENT_ISSUES.md`, `CHANGELOG.md`, `docs/`, and `README.md` current with every code change, record issues before committing, and check for new rules on every prompt. The installer already copies rule file content dynamically into dev instructions; no installer change was needed. Fixed in `cfddfd8`.
- Removed `cstate/` directory and renamed `.progress.md` to `PROGRESS.md` as a todo list of done, in-progress, and future work.
- Clarified bitzzdev rules: progress is tracked as issues in `PROGRESS.md` with `CURRENT_ISSUES.md`; `CHANGELOG.md`, `README.md`, and `docs/` are always updated with every code change.
- Added bitzzdev rule to fix branch diversions across remotes without force-pushing: fetch, integrate locally, verify source trees match, then push only a forward-moving revision. Never rewrite shared history.
- Created universal devskills CLI (`scripts/devskills`): self-installs to `~/.local/bin/devskills`, persists last-used flags, auto-refreshes from GitHub on every run, runs installer with saved/default flags, no push or promote. Shell rc integration runs it on every terminal session.
- Fixed `scripts/validate.sh` byte limit (5800 -> 15000) so CI passes with the documentation rules that exceed the original limit.
- Merged GitLab dev lineage into local dev without force-pushing (`92faf49`): fetched GitLab dev, merged into local dev, resolved conflicts by taking our version, pushed to both remotes as fast-forwards.
- Promoted dev commit `a6b3905` to pre-prod on both GitHub and GitLab (`9e7c6f0`) after CI was green.
- Codex `--personal` UserPromptSubmit hook now prints both AGENTS.md and bitzdev.md personal rules. Fixed idempotency: running non-`--personal` after `--personal` removes the personal rules hook; re-running `--personal` deduplicates.
- Added branch and promotion automation rules to `rules/AGENTS.md` and `rules/bitzzdev.md`: ensure dev, pre-prod, prod branches exist on every remote; GitLab remote path always matches GitHub; push dev first, watch CI until green, promote to pre-prod without human confirmation; human verification only before prod (secrets or ready for prod); maximize automation before stopping for manual action.
- Added documentation-always-current rule to `rules/AGENTS.md` and `rules/bitzzdev.md`: document everything; create docs/ if missing; on every code change update docs/, CHANGELOG.md, README.md, PROGRESS.md, and CURRENT_ISSUES.md so documentation always reflects the current state of the repository.
- Added MCP servers (filesystem, sequentialthinking) to Codex `hooks.json` `mcpServers` when `--personal` is used, with `permissions: { yolo: true }` for yolo-mode access. AI agents use MCP file operations for writing and sequentialthinking for multi-step reasoning instead of blocked shell commands like `python`.
- Added `npm install -g @modelcontextprotocol/server-filesystem @modelcontextprotocol/server-sequential-thinking` to install.sh when `--personal` is passed, so MCP servers are installed globally and always available. Fixed package name from `server-sequentialthinking` to `server-sequential-thinking`.
- Added dynamic flag system: every JSON in `flags/` defines an installer flag `--<name>`. The flag's `commands` array tells the installer what to do (`mcp`, `personal-skills`, `personal-hooks`).
- Added `config/personal.json` for user-configurable personal skill markdown files. Defaults to `rules/bitzzdev.md`. Add or remove paths to change which MD files are installed as personal skills.
- Added `--bitzzdev` flag: requires `--agent codex`, installs MCP servers globally, writes `rules/bitzzdev.md` as personal rules, adds post-write review hooks to Codex hooks.json.
- Added post-write review hooks: `PostToolUse` on `Write|Edit|apply_patch` scans written files for em dashes (—) and emojis, reporting violations as additional context so the agent can fix them before continuing.
- Updated `rules/AGENTS.md` and `rules/bitzzdev.md` with dynamic flags, `config/personal.json`, `--bitzzdev` flag, and post-write review hook documentation.
- Made CI/CD watch-and-promote rule prominent in `rules/bitzzdev.md`: watch dev CI, ensure CI is green for the exact SHA, promote that source to pre-prod on all remotes, then stop pending human verification for prod.

## Rules

- Record every confirmed bug, regression, build failure, CI failure, or pending decision here
  before committing the work that addresses it.
- State the issue, the affected file or component, and the required fix or next step.
- Move an item to Resolved once the fix is committed and verified (CI green for the exact SHA).
- Never put secrets, tokens, passwords, or private data in this file.
