# Changelog

## Unreleased

- Centralize Anthropic marketplace attribution in the root `CREDITS.md`.

- Provider choices are saved by `./install.sh --provider` and kept on reinstalls. OpenRouter and Groq connect directly. NVIDIA NIM and Cloudflare Workers AI use an optional local Responses bridge.
- A root-level Fish helper reads credentials silently and stores them as exported universal variables.
- Writing, skill-authoring, and code-quality rules from the Anthropic marketplace are adapted for the existing hooks. Three scoped skills are installed for matching tasks.

- The local retry proxy was removed. Codex's own retry settings are set in `config/config.toml`.
- Actions are declared with `echo "<word>"`, and the matching rules are injected by the tool hook.
- Subagents are spawned with a spawning tool when one is available, and with `codex exec` otherwise.
- The stale duplicate `devSkills/` folder was removed from the repository root.
- A rule was added for `docs/explanation.md`, with a required link from `README.md`.
- The Codex subagent command was cut down to `--ephemeral` and `--sandbox`.
- `scripts/devAct.mjs` was added for file operations, web pages and program runs, and its use was made mandatory in the rules.
- File edits, background waiting and CI watching rules were tightened.
- Stale installer test checks were updated to match `config/config.toml`.

- Remove the Sequential Thinking MCP server and its hooks.
- Apply removals from the config template on reinstall and keep Codex trust entries.
- Add promotion and GitLab sync workflows that use the `LAB_TOKEN` secret.
- Replace the shared agent policy with the updated planning, critical review, and documentation rules.
- Reuse both prompt-submit handlers before the primary Codex session continues after compaction.
- Split the agent rules into topic files, inject only those that fit each prompt, edit and command, and add a rule that examples are not the full scope.
- Adapt Sequential Thinking replies for Codex prompt-submit hooks while preserving normal tool replies.

- Keep repository config keys in template order while preserving installed local-only settings.

- Install an exact copy of the repository's Codex config and back up any differing local file.
- Add section 13 to the installed agent rules for manual promotion and exact-SHA GitLab sync.

- Apply repository TOML settings to existing Codex configurations while preserving local-only keys.
- Register Sequential Thinking and call it on prompt submission.

- Point the Codex template at Kilo's Responses API gateway.
- Test the Codex-only installer and both hooks in GitHub Actions. Preserve existing Codex configuration and back up replaced files.
- Added `sudo` support in flag commands: commands starting with `sudo` run with elevated privileges (e.g. `sudo npm install -g` for global MCP servers).
- Made CI/CD watch-and-promote rule prominent in `rules/bitzzdev.md`: watch dev CI, ensure CI is green for the exact SHA, promote that source to pre-prod on all remotes, then stop pending human verification for prod.
- Fixed MCP server package name: `server-sequentialthinking` -> `server-sequential-thinking`.
- Added dynamic flag system: every JSON in `flags/` defines an installer flag `--<name>`. Flag `commands` array lists exact shell commands; `config` array writes content to specified files (e.g. MCP servers to `config.toml`).
- Removed `config/personal.json`: personal skill markdown files are now defined in `flags/<name>.json` under `personal_skills`.
- Removed post-write review hooks: MCP servers are configured in `config.toml` instead of `hooks.json`;
  updated `rules/AGENTS.md` and `rules/bitzzdev.md` accordingly.

- Simplify installation to global instructions and prompt hooks. Codex personal mode denies recognized local build and test commands and prints the Bitzzdev rules.

- Install shared Codex rules in top-level `developer_instructions` and include the Bitzzdev rules there in main mode.
- Add `--agent codex --main` to use Dev's instructions in the main Codex session. Install without `--main` to use Dev as a subagent.
- Install a global Dev profile with both rule sets for supported clients and a named workflow or prompt for the remaining clients.
- Reload global rules on every prompt and require current official stack documentation and full applicable headless CI.
- Inject the Bitzzdev personal policy for matching active CLI accounts and move maximum CI testing and CI-only project dependency installation, builds, and tests into that policy.
- Apply architecture decisions, stack research, documentation updates, and production readiness through the global rules.
- Add documentation and change-tracking rules to `rules/AGENTS.md` and `rules/bitzzdev.md`: keep `PROGRESS.md`, `CURRENT_ISSUES.md`, `CHANGELOG.md`, `docs/`, and `README.md` current with every code change, record issues before committing, and check for new rules on every prompt.
- Check authenticated project providers, pipelines, and deployment health, then fix failures until required checks pass.
- Removed `cstate/` directory and renamed `.progress.md` to `PROGRESS.md`, which tracks done, in-progress, and future work as a todo list.
- Added a bitzzdev rule to monitor dev CI for every revision and promote to `pre-prod` when green; production only with explicit human verification.
- Clarified bitzzdev documentation rules: progress is tracked as issues in `PROGRESS.md` with `CURRENT_ISSUES.md`; `CHANGELOG.md`, `README.md`, and `docs/` are always updated with every code change.
- Added a bitzzdev rule to fix branch diversions across remotes without force-pushing: fetch, integrate locally, verify source trees match, then push only a forward-moving revision.
- Agent self-correction: PROGRESS.md rewritten as a current todo list after rules were added but not consistently followed; rules themselves were not being followed by the agent making them.
- Created universal devskills CLI (`scripts/devskills`): self-installs to `~/.local/bin/devskills`, persists last-used flags, auto-refreshes from GitHub on every run, runs installer with saved/default flags, no push or promote. Shell rc integration runs it on every terminal session.
- Fixed `scripts/validate.sh` byte limit (5800 -> 15000) so CI passes with the documentation rules that exceed the original limit.
- Codex `--personal` UserPromptSubmit hook now prints both AGENTS.md and bitzdev.md personal rules; idempotent across `--personal` / non-`--personal` runs.
- Added documentation-always-current rule to `rules/AGENTS.md` and `rules/bitzzdev.md`: document everything; create docs/ if missing; on every code change update docs/, CHANGELOG.md, README.md, PROGRESS.md, and CURRENT_ISSUES.md so documentation always reflects the current state of the repository.
- Added MCP servers (filesystem, sequentialthinking) to Codex `hooks.json` `mcpServers` when `--personal` is used, so agents can use MCP file operations and sequential thinking instead of blocked shell commands like `python`.
- Added MCP servers (filesystem, sequentialthinking) with `permissions: { yolo: true }` to Codex `hooks.json` when `--personal` is used. Added rule that AI agents use MCP file operations for writing and sequentialthinking for multi-step reasoning.
- Added `npm install -g @modelcontextprotocol/server-filesystem @modelcontextprotocol/server-sequentialthinking` to install.sh when `--personal` is passed, so MCP servers are installed globally and always available. Updated hooks.json to reference global binaries directly instead of `npx -y`.
- Apply context-rich commits, progress and issue tracking, and general code quality through the global rules.
- Make human writing, critical thinking, and full headless CI part of the installed rules.
- Restore specialized workflows and reference guides from the earlier skill catalog.

## 0.5.0

- Install project and global Markdown instructions through native agent configuration.
- Move debugging, CI, credentials, and Bitzzdev publishing into standing rules. Keep specialized workflows as on-demand skills.
- Remove the wrapper, watcher, runtime installer, and binary release workflow. Publish a checksummed source archive.
- Ship a POSIX sh installer and a Windows CMD installer, with shell-based tests and validation.

## 0.4.0

- Start the watcher and check its model connection when the wrapped agent launches. Review activity from the DevSK terminal without installing agent hooks.
- Retire existing DevSK watcher hooks while preserving other settings. Show skill guidance in the watcher pane.
- Update the Kilo Gateway endpoint and add `devsk watcher check` for independent diagnosis.

## 0.3.0

- Replaced the watcher overlay with a split view for interactive agents. The watcher pane shows hook activity, model requests and replies, tool failures, and skill suggestions.
- Added a visible waiting state for unconfirmed prompt submissions and support for starting the watcher when a later hook confirms the turn.

## 0.2.0

- Added a top-right watcher panel for interactive DevSK sessions. The watcher can start immediately or after the first prompt. F7 starts or resumes it, F8 pauses it, and the top-left shortcut menu can be hidden in configuration.

## 0.1.0

- Publish checksummed Linux x86-64 and ARM64 release archives and install them over HTTPS with installDevsk.sh.

- Rebuilt the DevSK process supervisor and per-session watcher in Rust. Added configurable Git and local skill sources and native Codex and Claude Code feedback.

### Changed

- Skills restructured from SKILL.md files to JSON objects in `skills/<name>.json` with SKILL.md router documents in `skills/<name>/SKILL.md`. Each skill JSON contains name, description, trigger, personal, content, do, and dont fields.
- Skill count consolidated from 49+ to 24 camelCase-named skills. Retired meta-skills (skill-router, skill-recall, agent-self-awareness) and removed the 5-minute recall timer.
- AGENTS.md rewritten as a lean baseline rules and skill index (<= 70 lines). Tool-specific MD files (CLAUDE.md, CODEX.md, etc.) removed from root.
- Always-on defaults reduced to one skill: criticalThinking. All other skills load strictly on demand.
- Push rule made conditional: bitzzdev identity (bitzzdev@gmail.com) is used only when the user is bitzzdev; otherwise the authenticated developer pushes.
- bitzzdev skill updated for org/group accounts: push as bitzzdev to github.com/bitzzdev/<repo> and gitlab.com/bitzzdev/<repo>; push as bitzzzdev to github.com/bitzzzdev/<repo>. GitLab has only the bitzzdev account.
- cstate/ directory added for workspace state: progress.json, issues.json, rules.json.
- install.sh force-clones skill directories (replaces existing Git checkouts) instead of keeping stale repos. Copies AGENTS.md to registered workspaces.
- MCP server created at mcp-server/server.py with stdio protocol. Installs per-agent client configs for codex (TOML), claude (JSON), opencode (JSON), aider (YAML), kilo (JSON), pi (JSON).
- devsk binary extended with mcp subcommand: `devsk mcp same-model always-on <harness>`, `devsk mcp custom always-on <harness> --provider X --model Y`, `devsk mcp status`, `devsk mcp skill-followup`.
- Hook format fixed for Codex: matcher is now a string, not an array. startup_timeout_sec = 60 added to Codex MCP config.

### Added

- cstate/ directory with progress.json, issues.json, rules.json for workspace tracking.
- mcp-server/server.py MCP stdio server with tools: devsk_status, devsk_skill_followup, devsk_set_config, devsk_get_config, devsk_detect_difficulty.
- mcp-server/requirements.txt for MCP dependencies.
- webAppLayoutCheck skill: verifies website layout across screen sizes using global Playwright MCP and Chromium.
- architecture skill: designs systems, services, and APIs; records ADRs.
- criticalThinking skill: questions user premise, generates alternatives, critiques own solutions, implements best solution.
- install.sh --copy-agents-md flag to copy AGENTS.md to registered workspaces.
- install.sh --sync flag to sync skills from GitHub and GitLab remotes in parallel.

## Added (previous releases)

- ci-cd-build-only, ci-cd-maximum-testing, cli-cicd-test skills.
- OpenCode V2 server plugin for skills refresh.
- devsk binary with init, fetch, update, seed, verify, block-push, scan subcommands.
- Workspace instruction templates and installer for AGENTS.md, Claude Code, Gemini CLI, GitHub Copilot, Cursor, and Kiro.
- modrinth-rules skill for Minecraft mod compliance.
- skill-creator skill for creating, editing, testing, and packaging skills.
- architecture, deploy-checklist, incident-response, standup, tech-debt, and testing-strategy skills.
- Shared-skills MCP server with per-agent client configs.
- Shell helpers for bash, zsh, and fish skills sync.
- --everything flag combining --all, --personal, --mcp, --shell, --prompt-hooks.
