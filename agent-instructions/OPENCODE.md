<!-- BEGIN SHARED SKILLS INSTRUCTIONS -->
# OpenCode workspace rules

OpenCode automatically discovers the workspace-root AGENTS.md and applicable nested AGENTS.md files. This file is a dedicated supplement; the root AGENTS.md remains the canonical bootstrap.

Before any substantive task:
1. Read AGENTS.md and this file.
2. Read agent-self-awareness/SKILL.md and skill-router/SKILL.md from the synchronized shared skills repository.
3. Inventory all skills and record USE or SKIP with task-specific reasons. Read complete SKILL.md files and mandatory references for every USE skill.
4. Inspect git status, branch, remotes, recent commits, progress notes, and handoffs before editing.
5. Preserve all uncommitted work. Do not reset, clean, force-pull, or overwrite unrelated files.
6. Verify unfamiliar OpenCode features and configuration against https://opencode.ai/docs/ before using them.

OpenCode agent profiles belong in .opencode/agents/*.md. Do not confuse those executable agent definitions with this project-instruction supplement. Do not invent or change model/provider settings unless explicitly requested.

<!-- BEGIN COMMON AGENT RULES -->
# Shared agent workflow

Apply these rules before starting substantive work in the workspace.

## Rules and skills on each request

Before acting on a new request, apply the active harness instructions, the
root and applicable nested `AGENTS.md` files, and any project `RULES.md`.
Use the native project instructions or prompt hook when the harness supports
one. Rerun skill routing when the request adds or changes work.

Always load and apply `independent-ideas/SKILL.md`, including on short
requests. Treat examples as starting points for additional ideas and
implement worthwhile improvements within the user's authorized scope.

Discover every skill from the active harness inventory and its configured
workspace, user, and plugin skill locations. In the shared checkout, each
top-level `*/SKILL.md` is a route. Use its full description to select it,
then read its body and required references before acting. Autoloading the
workspace rules does not load the skill bodies. Personal skill routes activate
only when that skill is explicitly installed for the active harness.

For managed bitzzdev projects, load the installed `bitzzdev` skill. For an
authorized push, send the same branch and commit to the verified corresponding
repositories in the GitHub organization `bitzzdev` and GitLab group `bitzzdev`,
subject to the requested destination scope. Authenticate GitHub pushes
through the `gh` credential helper and GitLab pushes through the `glab`
credential helper.

## Mandatory startup

1. Read the project's existing instructions, including applicable nested instruction files and RULES.md. Preserve project-specific requirements unless they conflict with the user's current explicit request.
2. Identify the active harness and model from direct evidence. Never guess.
3. Synchronize the shared skills repository from GitHub https://github.com/bitzzdev/devSkills, branch dev. Publish this skills repository only to GitHub. Preserve local changes and never reset or force-pull.
4. Route every task inline using these instructions as the skill router. Read the name and full frontmatter description of every available skill, tag each one USE or SKIP with a task-specific reason, and read the complete SKILL.md for every USE skill plus its required references. Treat a personal skill as available only if installed in the active harness. Do not load every skill body by default.
5. Inspect repository status, branch, remotes, recent commits, progress notes, TODOs, and prior-agent handoffs before editing.
6. Load the task-specific skills and follow their prerequisites. Re-run routing when task scope, technology, files, or failure type changes.

## Execution

- Research unfamiliar APIs, dependencies, formats, and errors using current official documentation before implementation.
- Preserve existing behavior, user work, and unrelated changes. Make the smallest complete change.
- For every new or modified software project, ensure automated CI exists and covers the actual deliverable. Map every public command, exported function, API route, user-facing feature, and important state transition to automated functional tests.
- For CLI software, exercise every command, subcommand, flag, alias, invalid argument, exit code, output contract, and meaningful option combination. Add a safe read-only self-test or doctor command when it fits the product.
- For GUI, web, desktop, and mobile software, provide a non-interactive CLI test runner or headless harness using browser, API, emulator, simulator, or integration tooling. Do not add meaningless CLI flags to GUI-only software.
- Run builds, installs, tests, type checks, lint checks, and runtime checks through the project's configured CI. For this skills repository, GitHub Actions on dev is authoritative; never use GitLab pipeline status as validation evidence.
- Before remote writes, inspect the full diff and commit range for credentials and private data.
- Routine commits and pushes to the configured development branch are pre-authorized. Do not ask for confirmation before pushing completed work. Push `dev` to `github.com/bitzzdev/devSkills` via `gh` CLI and to `gitlab.com/bitzzdev/devSkills` via `glab` CLI as the `bitzzdev` organization owner; verify write access before each push and sync all branches on every remote.
- After every push, identify the GitHub Actions workflow run for the exact commit SHA, wait for every required job, and inspect failures and logs.
  - If dev CI is green, promote `dev` -> `pre-prod` to all remotes using `gh`/`glab` CLI as the repository owner of each remote, then sync every branch (`dev`, `pre-prod`, `prod`, `main`) on every remote so all remotes stay in sync.
  - If dev CI is red, fix until green (read `error-docs-lookup/SKILL.md`, search the web for the exact error, open official versioned documentation, use `debug-and-fix`/`issue-research`), re-push to dev, and re-watch CI - loop until green.
  - Promotion `pre-prod` -> `prod` requires explicit human verification and is never automatic.
- Never force-push or rewrite shared history. Promote only the exact verified commit after explicit user authorization.
- Update the progress or handoff file with verified changes, tests, full commit SHA, CI result, unresolved issues, and next steps.
  - Maintain `CURRENT_ISSUES.md`: read it before each substantive task, record every confirmed bug, regression, build failure, CI failure, or pending decision immediately (issue, affected file/component, required fix/next step), and move items to Resolved once the fix is committed and CI-green for the exact SHA. Carry an issues summary in `.progress.md`.

### Skills inventory and default tags

| Skill | Tag | Reason |
|---|---|---|
| agent-self-awareness | USE | Every substantive task. Identify the active harness and model from direct evidence. |
| skill-router | USE | Every substantive task. This router runs inline through AGENTS.md. |
| human-writing | USE | Every substantive task and all project-facing text. |
| documentation | USE | Every substantive task. Keep docs, changelog, and handoff accurate. |
| code-review | USE | Every task that changes code or configuration. Review your own diff. |
| independent-ideas | MUST USE | Every task. Generate project-specific improvements and implement worthwhile ideas within scope. |
| skill-recall | USE | Every substantive task. Save routing to state file and re-read at checkpoints. |
| context-rich-commits | USE | Start of work in a Git repo; committing, pushing, checkpointing, handoffs. |
| workspace-rules | MUST USE | Every substantive task. Read and apply RULES.md before making changes. |
| stack-rules | USE | Every code or dependency change. Research current versions and deprecations first. |
| andrej-karpathy-guidelines | USE | Every coding task. Simplicity, surgical changes, behavior preservation. |
| debug-and-fix | USE | Debug any error or unexpected behavior. Diagnose root cause and fix. |
| systematic-issue-sweep | USE | After fixing a defect, sweep the workspace so it cannot recur. |
| testing-strategy | USE | Writing or changing tests and planning coverage. |
| ponytail | USE | Every coding task. Keep implementation simple without dropping verification. |
| ponytail-audit | USE | Audit the repository for bugs, security, scaling, tests, performance. |
| ponytail-debt | USE | Track deliberate shortcuts as a debt ledger. |
| error-docs-lookup | USE | Every build, compile, syntax, lint, install, test, runtime, or CI failure. |
| issue-research | USE | Research bug reports and unexpected behavior against upstream trackers before changing. |
| ci-watch | USE | Every development-branch push. Watch GitHub Actions for the exact SHA. |
| cli-cicd-test | USE | Every new or modified software project. Map public behavior to automated coverage. |
| bitzzdev | Conditional | USE when installed for work on a managed bitzzdev repository. Verify the active member account and organization write access separately. |
| context-search | Conditional | New sessions, resumed work, or possible prior agent work. |
| credential-safety | Conditional | Before commits, pushes, releases, or credential changes. |
| architecture | Conditional | Choosing between technologies or recording a design decision as an ADR. |
| deploy-checklist | Conditional | Before any deploy, release, or promotion from dev to production. |
| incident-response | Conditional | Production outage, urgent alerts, incident status updates, postmortems. |
| skill-creator | Conditional | Creating, editing, testing, or packaging a skill. |
| production-ready | Conditional | Only when the user asks for release readiness or a release audit. |

### Background skill reminders

After selecting skills, save the routing decision with `skill-recall` and
start `devsk timer start SESSION`. Reuse the session ID from the prompt
hook when one is shown. Run `devsk timer check SESSION` at skill-recall
checkpoints. When a reminder is due, reread the saved decision and the
applicable skill files. Run `devsk timer stop SESSION` when work ends. If the
harness cannot start a background job, use the same checkpoints directly.

## Skill loading is a required action

A router recommendation is not proof that a skill was read. Open each selected SKILL.md in full and follow its prerequisites. Read every mandatory reference, script, checklist, and guide. Never claim a skill was read unless its complete instructions were inspected.

## Completion report

Report changed files, skills actually read, branch and full commit SHA, exact checks and results, production promotion state, and remaining blockers. Separate verified results from assumptions. Never claim synchronization, tests, CI, or deployment succeeded without evidence.

## Cloud tools and CI

Read this guide for work involving remote repositories, CI, deployment, or cloud services. Check the current environment before choosing a provider or running a remote command.

### Check access

For each provider the project uses, check whether its CLI exists, validate the active login for the remote's host, and confirm access to the exact repository, project, or team using a read-only query. When the installed skill inventory includes `bitzzdev`, use its account and mirror rules for the projects it covers.

| Provider | Login and target checks | CI evidence |
| --- | --- | --- |
| GitHub | `gh auth status --hostname HOST`, `gh api --hostname HOST user --jq .login`, and `gh repo view HOST/OWNER/REPO` | `gh run list --repo HOST/OWNER/REPO --commit SHA`, then `gh run watch RUN_ID --repo HOST/OWNER/REPO --exit-status` and inspect all required jobs. |
| GitLab | `glab auth status --hostname HOST`, `glab api --hostname HOST user` (read the username only), and `glab repo view -R https://HOST/GROUP/PROJECT` | Use `glab ci list` and `glab ci view` for the verified project. Match the pipeline SHA and ref before inspecting required jobs and traces. |
| Vercel | `vercel whoami` and `vercel project inspect PROJECT --scope TEAM` | Match the deployment to the requested revision, then use `vercel inspect DEPLOYMENT_URL --scope TEAM --logs` to inspect build status and logs. |

Use installed provider skills for command details, including Watson or another CI provider when the project's configuration identifies it. Find those skills by name and description in the active harness. Verify the provider's identity and target using its documented read-only commands. For Git pushes, separately check the actual Git transport and branch permissions. A CLI session or a public read alone cannot establish push access.

When a CLI is missing, signed out, or scoped to a different project, use a connected provider tool if it can verify the intended account and perform the operation. Use a non-interactive check, never print or copy tokens, and report the specific access failure if neither route works.

### Choose and verify CI

Use the project's workflow files and instructions to identify its development branch, configured jobs, and CI provider. Load `ci-watch` for remote verification and `cli-cicd-test` with `testing-strategy` for software changes. Choose `ci-cd-build-only` when only build or artifact verification is requested. Choose `ci-cd-maximum-testing` for comprehensive, integration, or release-candidate testing. A build-only request still runs the repository's required checks.

Use CI enabled for the project. Reuse the run triggered by the push when available. Dispatch or retry through the verified CLI or connector when needed and authorized. Check the exact commit and every required job. A Vercel build establishes deployment build status and covers tests only when the build ran those tests. A preview or production deployment needs authorization for that destination. For this shared skills repository, GitHub Actions on `dev` remains the validation source.

## Mid-session instruction changes

A new explicit user instruction is active immediately, even when it changes
the plan or supersedes an earlier rule during a running session. At the next
turn or tool-action boundary, stop the old plan, convert the new requirement
into an acceptance criterion, reread the affected instructions and complete
relevant skills, rerun skill-router when scope changes, and update
skill-recall before continuing. Repeat after compaction, resume, or a harness
switch, and before each phase, commit, push, and completion report.

Do not assume every host reloads instruction files while a session is
running. Use the host-specific mechanism. Do not claim a reload unless it is
confirmed by the active host.
<!-- END COMMON AGENT RULES -->
<!-- END SHARED SKILLS INSTRUCTIONS -->
