# Progress

## Done
- [x] Verified the updated policy and compact-specific hook configuration and command output in [GitHub Actions](https://github.com/bitzzdev/devSkills/actions/runs/52812748071).
- [x] Verified the Sequential Thinking adapter with the real MCP server in [GitHub Actions](https://github.com/bitzzdev/devSkills/actions/runs/52803465432).
- [x] Verified template key positions, local-only settings and TOML types, backups, and idempotent upgrades in [GitHub Actions](https://github.com/bitzzdev/devSkills/actions/runs/52802375558).
- [x] Verified existing-config updates, local-only settings, backup, idempotence, and Sequential Thinking registration in [GitHub Actions](https://github.com/bitzzdev/devSkills/actions/runs/52796338472).
- [x] Verified the simplified Codex-only installer and both hooks in [GitHub Actions](https://github.com/bitzzdev/devSkills/actions/runs/52788891184).
- [x] Added documentation and change-tracking rules to `rules/AGENTS.md` and `rules/bitzzdev.md`.
- [x] Renamed `.progress.md` to `PROGRESS.md` todo list, removed `cstate/`.
- [x] Added bitzzdev rule to fix branch diversions without force-pushing.
- [x] Fixed validate.sh byte limit so CI passes with documentation rules.
- [x] CI green for all commits on GitHub dev.
- [x] Merged GitLab dev lineage into local dev without force-pushing; pushed merge to both GitHub and GitLab dev (fast-forwards).
- [x] Promoted dev commits to pre-prod on both GitHub and GitLab.
- [x] Added branch and promotion automation rules to `rules/AGENTS.md` and `rules/bitzzdev.md`.
- [x] Added documentation-always-current rule to `rules/AGENTS.md` and `rules/bitzzdev.md`.
- [x] Removed post-write review hooks: MCP servers configured in `config.toml` instead of `hooks.json`; removed `config/personal.json`; personal skills in `flags/<name>.json` under `personal_skills`.
- [x] Replaced `printf && cat AGENTS.md` hook command with `scripts/injectRules.mjs` Node.js script that prints rules to stdout.
- [x] `install.sh` installs `scripts/injectRules.mjs` alongside config.toml, hooks.json, and scripts.
- [x] `hooks/hooks.json` UserPromptSubmit and SessionStart(compact) hooks now call `injectRules.mjs` via Node.js.
- [x] Created `rules/bitzzdev.md` with bitzzdev-specific rules for documentation tracking, CI/CD watch-and-promote, and diversion fixes without force-push.
- [x] Added `.github/workflows/promote.yml` for manual promotion of dev to pre-prod with exact SHA input and green CI requirement.
- [x] Added `.github/workflows/gitlab-sync.yml` to sync dev to GitLab on every push to dev.
- [x] Removed MCP hooks and MCP server configuration: hooks no longer call Sequential Thinking MCP tool.
- [x] Removed `[mcp_servers.sequential-thinking]` from config.toml.
- [x] Removed `scripts/sequentialThinking.mjs` and its installation from install.sh.
- [x] Removed sequential-thinking checks from validate.yml and shell/test_codex_install.sh.
- [x] Removed `config/quiet.config.toml` from installer.

## In progress
- [ ] Verify exact Codex config replacement, backups, and the installed section 13 in GitHub Actions.
- [ ] Sync and promote the tested Codex-only source on GitHub and GitLab.

## Future plans
- [ ] Promote to prod only with explicit human verification of the exact `pre-prod` revision.
