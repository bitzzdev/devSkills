# Plan

## Refresh shared agent rules after compaction

Status: Reviewed

Replace the installed policy with the supplied text. Reload it from the active Codex home after manual and automatic compaction and preserve the existing prompt behavior.

- Option 1: add a `PostCompact` hook. This matches compaction directly, but Codex's documented output schema does not support model context.
- Option 2: use `SessionStart` matched to `compact`. This event accepts additional model context. Verify that the pinned Codex dispatches it after compaction and that the shared hook uses the event's schema.
- Risks: returning the wrong event name can discard context. An unfiltered `SessionStart` would also run on startup and resume. Roll back by reverting the hook config and reinstalling.
- Tests: verify installed rules and event outputs through the headless installer workflow. Verify automatic Sequential Thinking still works if the hook is shared.

### Discussion and decision

An independent review traced local and remote compaction to the pinned Codex history replacement code, which queues `SessionStart` with source `compact`. The review found that sharing plain-text output is safe for the rules command and that the existing MCP adapter's continuation response is accepted by both events. The main review confirmed the separate `PostCompact` output schema lacks context and would silently discard a copy of the prompt command. A new wrapper was considered, but it would add installation and migration surface without changing dispatch. Use the compact-specific `SessionStart` matcher and mirror both prompt handlers. Test the exact matcher and handler equality to prevent drift.

### Self-review

The matcher was checked against the pinned Codex source. The event is queued before the next main-session model request and is skipped for native subagents. The installer still sources the policy from `rules/AGENTS.md`. A CI assertion was added to detect divergence between the two sets of handlers, with a separate comparison of the emitted rules. A live model compaction is outside the installer smoke test.

### Documentation checklist

- `README.md`, `CHANGELOG.md`, `PROGRESS.md`, `CURRENT_ISSUES.md`, `PLAN.md`, `docs/installer.md`, and `STACK-RULES.md` were updated.
- `USAGE.md` unaffected: command usage remains in the updated installer reference.
- `SECURITY.md` unaffected: supported versions and reporting are unchanged.
- `CONTRIBUTING.md` and `CODE_OF_CONDUCT.md` unaffected: contribution mechanics and contributor conduct are unchanged.
- `TERMS_AND_CONDITIONS.md` and `PRIVACY.md` unaffected: legal terms are outside this change, which uses the already configured local rules file and fixed MCP checklist.
- `LICENSE` and third-party notices unaffected: dependencies and licensing are unchanged.
- `SUPPORT.md` unaffected: support instructions are unchanged.
- `.env.example`, `.gitignore`, and `.editorconfig` unaffected: environment variables, ignored paths, and editor conventions are unchanged.
- Issue and pull request templates and `CODEOWNERS` unaffected: issue intake and ownership are unchanged.
- CI/CD and dependency update configuration unaffected: the existing installer job runs the new assertion with the same dependencies.
- Deployment, rollback, backup, recovery, monitoring and architecture documents unaffected: no deployment surface or backup behavior changed. Reinstalling a reverted revision restores the earlier hook.

## Inject rule context into hooks via an mjs script

Status: Draft

Replace the `printf ... && cat AGENTS.md` command in `UserPromptSubmit` and
`SessionStart (compact)` hooks with an mjs script that reads `AGENTS.md` and
prints the rules to stdout, so any agent receives the context when hooks fire.
Also install `config/quiet.config.toml` through `install.sh`.

- Option A: add a new `injectRules.mjs` script in `scripts/`, install it into
  `CODEX_HOME/scripts/`, and point both hooks at it with `node`. The script reads
  `AGENTS.md` from `CODEX_HOME` and prints `FOLLOW THESE RULES LETTER BY
  LETTER\n\n<content>`. The hooks become `node "<codex>/scripts/injectRules.mjs"`.
- Option B: keep `printf && cat` but wrap it in an mjs script that shells out to
  `cat` via `child_process`. This adds a process indirection without benefit and
  couples the rules output to shell quoting.
- Risks: the mjs script must handle a missing `CODEX_HOME` gracefully, must not
  break when `AGENTS.md` is absent, and must print only the rules to stdout
  (diagnostics to stderr). Codex trusts hooks by hash, so changing the command
  requires re-trusting in `/hooks`. The installer must install the new script and
  update `hooks.json` idempotently.
- Tests: run `sh -n install.sh`, `node --check scripts/injectRules.mjs`, and the
  existing `sh shell/test_codex_install.sh` which asserts hook commands and
  prompt output. Add an assertion that the installed hook command runs `node` on
  the installed script and emits the AGENTS.md content.


### Criticize both sides / Decide

Subagent review rounds (Discuss and Second round) could not be completed in this environment: spawned `codex e --json --sandbox read-only` subagents did not return reports within a workable timeframe (multiple attempts, each stalled in extended internal research loops). Proceeding with main-agent self-review per section 3 step 7.

Status: Reviewed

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
