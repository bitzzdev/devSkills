# Plan

## Declared actions and `codex exec` fallback

Status: Draft

The goal is that rules are injected when an agent declares an action, and that `codex exec` is used only when no subagent spawning tool is available.

- Option 1: detect a lone `echo "<word>"` in the existing `PostToolUse` hook. No new hook or installed file is needed. A declaration can be skipped by an agent, so detection of real commands is kept.
- Option 2: add a separate script that is run by the agent and prints the rules. It does not depend on hooks, but it adds an installed file and a second path to keep current.
- Option 1 was chosen in the draft. The subagent rounds and compliance review of section 3 were not performed.
- Source: [Non-interactive mode](https://learn.chatgpt.com/docs/non-interactive-mode), read on 2026-12-31. The Codex hook documentation and the pinned Codex 0.180.0 behavior were not rechecked.
- Risks: a lone `echo git` in a script injects rules that are not needed. Rollback is done by reverting the commit and reinstalling.
- Tests: hook cases were added to `shell/test_codex_install.sh`. They have not been run.

### Documentation checklist

- `README.md`, `CHANGELOG.md`, `PROGRESS.md`, `CURRENT_ISSUES.md`, `PLAN.md` and `docs/installer.md` updated.
- `docs/devact.md` unaffected: `devact` is unchanged.
- `docs/explanation.md` missing before this change, recorded in `CURRENT_ISSUES.md`.
- `SECURITY.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `LICENSE`, `.gitignore`, `.editorconfig`, templates, `CODEOWNERS`, dependency and CI configuration unaffected: policy, dependencies and workflows are unchanged.
- `USAGE.md`, `TERMS_AND_CONDITIONS.md`, `PRIVACY.md`, `SUPPORT.md`, `.env.example` and third-party notices are not present and are not changed here.

## Split rules, remove MCP, smarter installer and promotion workflows

Status: Draft

Changes were prepared outside the repository workflow. The subagent planning rounds and compliance review of section 3 were not performed and MUST be completed before this is pushed. Removal of config keys uses a snapshot of the last installed template; the alternative, a fixed list of retired keys, was rejected because it needs an edit for every removal.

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
