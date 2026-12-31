# Plan

## Refresh shared agent rules after compaction

Status: Reviewed

Replace the installed policy with the supplied text. Reload it from the active Codex home after manual and automatic compaction and preserve the existing prompt behavior.

- Option 1: add a `PostCompact` hook. This matches compaction directly, but Codex's documented output schema does not support model context.
- Option 2: use `SessionStart` matched to `compact`. This event accepts additional model context. Verify that the pinned Codex dispatches it after compaction and that the shared hook uses the event's schema.
- Risks: returning the wrong event name can discard context. An unfiltered `SessionStart` would also run on startup and resume. Roll back by reverting the hook config and reinstalling.
- Tests: verify installed rules and event outputs through the headless installer workflow.

### Discussion and decision

An independent review traced local and remote compaction to the pinned Codex history replacement code, which queues `SessionStart` with source `compact`. The review found that sharing plain-text output is safe for the rules command. The main review confirmed the separate `PostCompact` output schema lacks context and would silently discard a copy of the prompt command. A new wrapper was considered, but it would add installation and migration surface without changing dispatch. Use the compact-specific `SessionStart` matcher and mirror both prompt handlers. Test the exact matcher and handler equality to prevent drift.

### Self-review

The matcher was checked against the pinned Codex source. The event is queued before the next main-session model request and is skipped for native subagents. The installer still sources the policy from `rules/AGENTS.md`. A CI assertion was added to detect divergence between the two sets of handlers, with a separate comparison of the emitted rules. A live model compaction is outside the installer smoke test.

### Documentation checklist

- `README.md`, `CHANGELOG.md`, `PROGRESS.md`, `CURRENT_ISSUES.md`, `PLAN.md`, `docs/installer.md`, and `STACK-RULES.md` were updated.
- `USAGE.md` unaffected: command usage remains in the updated installer reference.
- `SECURITY.md` unaffected: supported versions and reporting are unchanged.
- `CONTRIBUTING.md` and `CODE_OF_CONDUCT.md` unaffected: contribution mechanics and contributor conduct are unchanged.
- `TERMS_AND_CONDITIONS.md` and `PRIVACY.md` unaffected: legal terms are outside this change, which uses the already configured local rules file.
- `LICENSE` and third-party notices unaffected: dependencies and licensing are unchanged.
- `SUPPORT.md` unaffected: support instructions are unchanged.
- `.env.example`, `.gitignore`, and `.editorconfig` unaffected: environment variables, ignored paths, and editor conventions are unchanged.
- Issue and pull request templates and `CODEOWNERS` unaffected: issue intake and ownership are unchanged.
- CI/CD and dependency update configuration unaffected: the existing installer job runs the new assertion with the same dependencies.
- Deployment, rollback, backup, recovery, monitoring and architecture documents unaffected: no deployment surface or backup behavior changed. Reinstalling a reverted revision restores the earlier hook.

## Inject rule context into hooks via an mjs script

Status: Reviewed

Replace the `printf ... && cat AGENTS.md` command in `UserPromptSubmit` and `SessionStart (compact)` hooks with an mjs script that reads `AGENTS.md` and prints the rules to stdout, so any agent receives the context when hooks fire. Also install `config/quiet.config.toml` through `install.sh`.

Selected approach: Option A — new `scripts/injectRules.mjs` installed to `CODEX_HOME/scripts/`, referenced by both `UserPromptSubmit` and `SessionStart (compact)` hooks as `node "<codex>/scripts/injectRules.mjs"`. The script reads `AGENTS.md` from `CODEX_HOME`, prints `FOLLOW THESE RULES LETTER BY LETTER\n\n<content>` to stdout (diagnostics to stderr), and exits cleanly when `AGENTS.md` is missing. `install.sh` installs the new script, updates `hooks.json`, and installs `config/quiet.config.toml`.

### Self-review (step 7)

- `injectRules.mjs` prints only rules text to stdout; no extra output.
- Falls back gracefully when `CODEX_HOME`/`AGENTS.md` is missing (exit 0, empty stdout).
- Follows the existing `gitPostHook.mjs` pattern (Node.js, stdio-based).
- `install.sh` uses idempotent `install_file` (no-op when content matches).
- `hooks.json` updated for both UserPromptSubmit and SessionStart(compact).
- `config/quiet.config.toml` installed via `install_file`.
- CI validate.yml already checks `node --check` on mjs scripts and runs `sh shell/test_codex_install.sh`; test asserts hook commands and prompt output.
- No force-push; push to dev only; CI must be green before pre-prod promotion.

### Documentation checklist

- `rules/AGENTS.md`: unaffected (hook mechanics are configured in hooks.json/install.sh, not in rules text).
- `hooks/hooks.json`: updated (hook commands changed to node mjs script).
- `scripts/injectRules.mjs`: created.
- `install.sh`: updated (installs new script and quiet.config.toml).
- `docs/installer.md`: updated (table adds injectRules.mjs and quiet.config.toml).
- `shell/test_codex_install.sh`: updated (asserts new hook command and quiet.config.toml).
- `PROGRESS.md`, `CURRENT_ISSUES.md`, `CHANGELOG.md`, `README.md`: updated.
- `PLAN.md`: this entry.
- `USAGE.md`, `SECURITY.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `TERMS_AND_CONDITIONS.md`, `PRIVACY.md`, `LICENSE`, `SUPPORT.md`, `.env.example`, `.gitignore`, `.editorconfig`, issue/PR templates, `CODEOWNERS`: unaffected.

## Create bitzzdev.md rules and section 13 promotion and GitLab sync workflows

Status: Reviewed

Add missing `rules/bitzzdev.md` with bitzzdev-specific rules for documentation tracking, CI/CD watch-and-promote, and diversion fixes without force-push. Add `.github/workflows/promote.yml` and `.github/workflows/gitlab-sync.yml` for section 13 promotion and GitLab sync. install.sh remains Codex-only, installs config/config.toml, hooks/hooks.json, scripts, AGENTS.md, and quiet.config.toml.

Selected approach: Create `rules/bitzzdev.md` as a standalone rules file, add `.github/workflows/promote.yml` and `.github/workflows/gitlab-sync.yml` workflows.

### Self-review

- `rules/bitzzdev.md` contains rules for documentation tracking, CI/CD watch-and-promote, and diversion fixes without force-push.
- `.github/workflows/promote.yml` uses `workflow_dispatch` with exact SHA input, verifies SHA is on dev with green CI, promotes via fast-forward merge, syncs to GitLab, and verifies SHA match.
- `.github/workflows/gitlab-sync.yml` triggers on push to dev and syncs to GitLab via fast-forward merge.
- Both workflows use `--ff-only` merges, never `--force` or `--mirror`.
- `GITLAB_TOKEN` secret is required; recorded in `CURRENT_ISSUES.md` if missing.

### Documentation checklist

- `rules/bitzzdev.md`: created (new file).
- `.github/workflows/promote.yml`: created (new file).
- `.github/workflows/gitlab-sync.yml`: created (new file).
- `docs/installer.md`: updated (bitzzdev.md and workflows noted).
- `PLAN.md`: this entry.
- `PROGRESS.md`, `CURRENT_ISSUES.md`, `CHANGELOG.md`, `README.md`: updated.
- `USAGE.md`, `SECURITY.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `TERMS_AND_CONDITIONS.md`, `PRIVACY.md`, `LICENSE`, `SUPPORT.md`, `.env.example`, `.gitignore`, `.editorconfig`, issue/PR templates, `CODEOWNERS`: unaffected.

## Remove MCP hooks and MCP server configuration

Status: Reviewed

Remove MCP tool hooks from hooks.json, remove `[mcp_servers.sequential-thinking]` from config.toml, remove `scripts/sequentialThinking.mjs`, and remove sequential-thinking checks from install.sh, validate.yml, and shell/test_codex_install.sh.

Selected approach: Remove all MCP-related configuration and scripts since hooks (command hooks) are sufficient.

### Self-review

- `hooks/hooks.json`: removed the `mcp_tool` Sequential Thinking hook from UserPromptSubmit.
- `config/config.toml`: removed `[mcp_servers.sequential-thinking]` table.
- `scripts/sequentialThinking.mjs`: deleted.
- `install.sh`: removed installation of sequentialThinking.mjs.
- `.github/workflows/validate.yml`: removed `node --check scripts/sequentialThinking.mjs` and `node --check shell/test_sequential_thinking.mjs`.
- `shell/test_codex_install.sh`: removed sequential-thinking MCP checks.
- `docs/installer.md`: removed sequentialThinking.mjs from file table and MCP references.

### Documentation checklist

- `rules/bitzzdev.md`: unaffected (MCP removal does not change rules text).
- `hooks/hooks.json`: updated (MCP tool hook removed).
- `scripts/sequentialThinking.mjs`: deleted.
- `install.sh`: updated (sequentialThinking.mjs installation removed).
- `config/config.toml`: updated (MCP servers table removed).
- `.github/workflows/validate.yml`: updated (sequentialThinking checks removed).
- `shell/test_codex_install.sh`: updated (sequential-thinking checks removed).
- `docs/installer.md`: updated (MCP references removed).
- `PLAN.md`: this entry.
- `PROGRESS.md`, `CURRENT_ISSUES.md`, `CHANGELOG.md`, `README.md`: updated.
- `USAGE.md`, `SECURITY.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `TERMS_AND_CONDITIONS.md`, `PRIVACY.md`, `LICENSE`, `SUPPORT.md`, `.env.example`, `.gitignore`, `.editorconfig`, issue/PR templates, `CODEOWNERS`: unaffected.
