# Plan

## Centralize upstream credits

Status: Reviewed

Move Anthropic marketplace attribution into a root `CREDITS.md` and link it from the README. Preserve the installed guidance, skill metadata, and existing license notices.

- Option 1: move the existing attribution paragraphs and upstream links into the root credits file. This keeps source references in the repository and removes them from model context.
- Option 2: leave a short credits pointer in each installed file. This maintains attribution discovery from each installation, but local installs do not carry the repository README or credits file and the user asked to keep credits out of the rules.
- Stack: GitHub Markdown and repository-relative links, with the existing Node.js 24 and Codex 0.180.0 installer checks. [GitHub Markdown reference](https://docs.github.com/en/get-started/writing-on-github/getting-started-with-writing-and-formatting-on-github/basic-writing-and-formatting-syntax)
- Verify that all seven upstream references survive, installed text differs only by attribution removal, and the normal CI installation checks pass.

The competing review favored a single README link and moving the trailing attribution from the rules and both skills. The review found that a pointer in an installed file would resolve under the configured Codex or skills directory. Existing license notices were excluded from the move.

The second round confirmed both approaches and identified two checks. The seven URLs must be compared independently of the installer test, and the original license files must stay in place. Option 1 was selected. The main review found that a CREDITS pointer or installer copy would add maintenance without serving the requested root-file workflow.

- Updated `CREDITS.md`, `README.md`, `CHANGELOG.md`, `PROGRESS.md`, `CURRENT_ISSUES.md`, `PLAN.md`, and `docs/installer.md`.
- Other `docs/`, usage, security, contribution, conduct, legal and support files are unaffected because installation behavior and policy are unchanged.
- Licenses, third-party notices, configuration, ownership, templates, dependencies, CI and deployment files are unaffected. Rollback of the local rules is done by reinstalling a reverted revision or restoring an installer backup.

The docs updater checked the local links. Independent compliance review confirmed all seven upstream URLs in the root file and only attribution removed from installed guidance. CI and mirroring are pending.

## Provider selection, Fish credentials and marketplace rules

Status: Reviewed

Keep Kilo as the initial default. Add verified Responses-compatible options, persist the selected provider across installs, and install curated rules and portable skills. Add an interactive Fish helper that keeps credentials out of repository files.

- A config-only alternative is to ship provider tables, let users edit TOML directly, and route plugins with documentation. It has less code, but account-specific URLs and installer overwrites make selection error-prone.
- A provider selector in the existing installer can set the provider/model/context together and preserve the selected values on reinstall. Use native Responses endpoints where documented. NVIDIA NIM can be used through an explicitly configured Responses bridge.
- Claude-specific agents, shell hooks and marketplace integrations are not loaded wholesale. Adapt relevant review and authoring practices into the rule router, and use opt-in Codex skills where a task is specialized.
- Check free-tier quotas in the provider docs. Exercise selection, reinstallation, invalid input, host isolation, and hook routing in CI. Test Fish using dummy values only. Roll back by reverting and reinstalling or restoring the prior config backup.

### Stack sources

- Node.js 24 and Codex 0.180.0 are pinned in CI. The Codex CLI [slash command reference](https://developers.openai.com/codex/cli/slash-commands) documents model selection. The existing config uses `wire_api = "responses"`.
- [OpenRouter Responses](https://openrouter.ai/docs/api/reference/responses/overview), [OpenRouter quotas](https://openrouter.ai/docs/faq), [Workers AI compatibility](https://developers.cloudflare.com/workers-ai/configuration/open-ai-compatibility/), [Workers AI pricing](https://developers.cloudflare.com/workers-ai/platform/pricing/), [Groq Responses](https://console.groq.com/docs/responses-api), [Groq limits](https://console.groq.com/docs/rate-limits), [LiteLLM Responses](https://docs.litellm.ai/docs/response_api), and [NVIDIA NIM integration](https://docs.litellm.ai/docs/providers/nvidia_nim).
- [Fish universal variables](https://fishshell.com/docs/current/cmds/set.html) and [Anthropic marketplace catalog](https://github.com/anthropics/claude-plugins-official/blob/main/.claude-plugin/marketplace.json).
- The installed `devact` launcher was absent, so the checkout copy was used. Its web requests failed in this environment and the official pages were retrieved with the allowed curl fallback. GitLab was checked through the authenticated connector after the user directed work to continue.

### First review round

The first reviewer identified unconditional template precedence and the risk of separate selector and config writes. An explicitly persisted marker was considered, then rejected because interrupted writes could disagree. The competing reviewer proposed treating the installed TOML as the state and switching the model, provider and context as a unit. The main review identified a case where a default merge could still replace the saved pair. A compact alternative is to rederive known provider defaults from the installed provider name while leaving Kilo and unrelated settings on the existing update path. Account-specific endpoints must be reconstructed from known hosts.

### Second review round and decision

The simplicity review confirmed that both fresh installs and identical-config short circuits must be handled. The risk review identified credential routing and stream compatibility as preconditions. Cloudflare's direct Responses endpoint was found to require `stream: false`, so a direct entry was rejected. Use the existing config merger, preserve only supported provider selections, and use a documented loopback Responses bridge for Cloudflare and NVIDIA. Keep upstream keys in the bridge environment. Preserve Fish secret bytes, check the write result, and define a separate scope for input variables.

The marketplace items are adapted into original, locally routed engineering rules and workflow skills. External service credentials and executable plugin hooks are excluded. The existing validation run failed in the shell lint step before tests; the linter findings will be corrected in CI.

### Review and documentation checklist

- `README.md`, `CHANGELOG.md`, `PROGRESS.md`, `CURRENT_ISSUES.md`, `PLAN.md`, `STACK-RULES.md`, `docs/installer.md`, `docs/devact.md`, `docs/providers.md` and `docs/explanation.md` updated. Installer usage is in the provider and installer references.
- `SECURITY.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `LICENSE`, and third-party notices unaffected: reporting, contribution, conduct, licensing and vendored code are unchanged.
- `TERMS_AND_CONDITIONS.md`, `PRIVACY.md` and `SUPPORT.md` unaffected: no service is deployed and no new support or legal promises are made.
- `.env.example` unaffected: credential variable names and placeholders are in the provider reference and bridge example. `.gitignore` and `.editorconfig` unaffected: generated state remains in user configuration or CI scratch directories.
- Issue and pull request templates, `CODEOWNERS` and dependency update configuration unaffected: ownership and intake are unchanged. `.github/workflows/validate.yml` updated for Fish, selection tests and diagnostics.
- Deployment, rollback, backup, recovery, monitoring and architecture considered: the bridge is externally run, no deployment was added, and the current rollback uses the original config backup.
- Review confirmed the provider tuple is derived before writing the merged config, secrets enter via environment variables, and no marketplace executable or third-party credentials are installed. Live provider inference with credentials is outside the headless suite. The CI lint diagnostics and verification jobs will settle the current baseline failure.
- Compliance review found that a non-string installed provider could coerce to a supported key, and custom credentials from a prior endpoint could follow a managed provider to a new host. Type validation, an endpoint migration guard and regressions were added.
- A separate compliance reviewer passed the revised staged diff. Exact-revision CI, mirroring and promotion were pending.
- GitLab `pre-prod` already had the same tree as GitHub's former `pre-prod` at `44e9416` but a separate commit lineage. Its history is joined before promotion with the reviewed dev source tree preserved.

- CI annotated the shell lint failure as SC1007. The [ShellCheck guidance](https://www.shellcheck.net/wiki/SC1007) calls for an explicitly quoted empty assignment. Both instances were updated without changing directory resolution. The scoped compliance review passed.

- The Fish persistence check was diagnosed against [Fish startup source](https://github.com/fish-shell/fish-shell/blob/4.0.2/src/bin/fish.rs) and the [read reference](https://fishshell.com/docs/current/cmds/read.html). The isolated test now enables universal-variable synchronization, and `read --line` preserves leading whitespace. The scoped compliance review passed.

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
