# Progress

## In progress
- [ ] Verify the centralized credits revision through installer CI and same-SHA promotion.

## Done
- [x] Promoted the provider, Fish, and curated rules revision `ad08623` to `pre-prod` on GitHub and GitLab. [Promotion run](https://github.com/bitzzdev/devSkills/actions/runs/53153055591)
- [x] Verified provider selection, the Fish credential helper, and the routed quality rules and skills at `348a683`. [Installer CI](https://github.com/bitzzdev/devSkills/actions/runs/53152468916)
- [x] Matched GitLab `dev` to the verified GitHub revision. [GitLab sync](https://github.com/bitzzdev/devSkills/actions/runs/53152468845)
- [x] Verified the updated policy and compact-specific hook configuration and command output in [GitHub Actions](https://github.com/bitzzdev/devSkills/actions/runs/52812748071).
- [x] Verified the Sequential Thinking adapter with the real MCP server in [GitHub Actions](https://github.com/bitzzdev/devSkills/actions/runs/52803465432).
- [x] Verified template key positions, local-only settings and TOML types, backups, and idempotent upgrades in [GitHub Actions](https://github.com/bitzzdev/devSkills/actions/runs/52802375558).
- [x] Verified existing-config updates, local-only settings, backup, idempotence, and Sequential Thinking registration in [GitHub Actions](https://github.com/bitzzdev/devSkills/actions/runs/52796338472).
- [x] Verified the simplified Codex-only installer and both hooks in [GitHub Actions](https://github.com/bitzzdev/devSkills/actions/runs/52788891184).
- [x] Added `sudo` support in flag commands: commands starting with `sudo` run with elevated privileges (e.g. `sudo npm install -g` for global MCP servers).
- [x] Made CI/CD watch-and-promote rule prominent in rules/bitzzdev.md: watch dev CI, ensure green for exact SHA, promote to pre-prod, then stop pending human verification for prod.
- [x] Fixed jq `label` reserved-keyword failure in `codex --personal` install: renamed parameter to `$hook_name`.
- [x] Added documentation and change-tracking rules to `rules/AGENTS.md` and `rules/bitzzdev.md`.
- [x] Renamed `.progress.md` to `PROGRESS.md` todo list, removed `cstate/`.
- [x] Added bitzzdev rule to fix branch diversions without force-pushing.
- [x] Fixed validate.sh byte limit so CI passes with documentation rules.
- [x] CI green for all commits on GitHub dev.
- [x] Merged GitLab dev lineage into local dev without force-pushing; pushed merge to both GitHub and GitLab dev (fast-forwards).
- [x] Promoted dev commits to pre-prod on both GitHub and GitLab.
- [x] Codex `--personal` UserPromptSubmit hook prints both AGENTS.md and bitzdev.md personal rules.
- [x] Added branch and promotion automation rules to `rules/AGENTS.md` and `rules/bitzzdev.md`.
- [x] Added documentation-always-current rule to `rules/AGENTS.md` and `rules/bitzzdev.md`.
- [x] Removed post-write review hooks: MCP servers configured in `config.toml` instead of `hooks.json`; removed `config/personal.json`; personal skills in `flags/<name>.json` under `personal_skills`.
- [x] Added `config` array to flag JSON: writes content to specified files (e.g. MCP servers to `config.toml`).
- [x] Added `npm install -g` of MCP servers to install.sh when `--personal`/`--bitzzdev` is passed.
- [x] Fixed MCP server package name: `server-sequentialthinking` -> `server-sequential-thinking`.
- [x] Added dynamic flag system: every JSON in `flags/` defines an installer flag (e.g. `--bitzzdev`).
- [x] `--bitzzdev` installs MCP servers globally, writes bitzzdev.md (and custom md paths in `personal_skills`) as AGENTS.md content in config.toml `developer_instructions`, adds MCP config to config.toml.
- [x] Resolved MCP binary paths dynamically via `command -v` in config writing so binaries work across devices.
- [x] Added sequentialthinking thinking MCP hook on UserPromptSubmit (`tool: "sequentialthinking"`, input `{"thought":"${prompt}"}`); fixed stale `tool: "think"` that caused MCP error -32602.
- [x] All branches (dev, pre-prod) synced on GitHub and GitLab without force-pushing.

## In progress
- [ ] Verify exact Codex config replacement, backups, and the installed section 13 in GitHub Actions.
- [ ] Sync and promote the tested Codex-only source on GitHub and GitLab.

## Future plans
- [ ] Promote to prod only with explicit human verification of the exact `pre-prod` revision.
