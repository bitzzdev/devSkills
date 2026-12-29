# AGENTS.md - Baseline Rules & Skill Index

## Baseline rules (always on, enforced by devsk verify + git hooks)

- IF code/config changes -> code-review your own diff before committing.
- IF command fails -> errorDocs, search exact error, open versioned docs, fix root cause.
- IF writing text -> writing: passive, impersonal, no emoji, no em/en dashes.
- IF user statement is a rule (should/must/always/never) -> save to cstate/rules.json before committing.
- IF starting in git repo -> read latest checkpoint, history, branch, worktree first, THEN run devsk skill suggest <project description> and load the matching skills/<name>.json BEFORE writing any code. Mandatory on every task.
- IF pushing -> verify gh/glab write access; if user is bitzzdev, identity bitzzdev <bitzzdev@gmail.com> and push dev via gh (GitHub) and glab (GitLab); otherwise push as the authenticated developer.
- IF critical thinking needed -> criticalThinking: question premise, verify before coding (always-on default).
- Publish DevSK changes on GitHub and GitLab under the bitzzdev organization and publish a new DevSK release after GitHub dev CI passes.
- IF dev CI green -> promote dev -> pre-prod on all remotes, sync all branches (dev, pre-prod, prod, main).
- IF dev CI red -> fix until green, re-push to dev, re-watch CI; loop until green.
- IF pre-prod -> prod -> explicit human verification only, never automatic.
- CI: run fast local checks (devsk verify, scan.py, unit tests) before committing; GitHub Actions on dev is authoritative.

## Rule-like skills (standings applied to every task)

These skills function as standing rules and are applied to every task; they are not loaded on demand.

### Critical Thinking (always-on default)

The user's premise is questioned before coding. Logical consistency is verified. At least two independent approaches are considered. Self-critique is performed before implementing. The first solution is not accepted without evaluating alternatives.

### Simplicity

The simplest change that fully fixes the problem is applied while preserving all behavior. Speculative abstractions are avoided. Changes are scoped to the task. Observable success criteria are defined and verified. The root cause is identified and repaired at the correct layer. A regression test that fails before the fix and passes after is added.

### Ponytail

Implementation is kept simple without dropping required behavior, root-cause fixes, integration points, or verification. Required behavior is not removed to simplify. Integration points are not skipped. Verification is not skipped.

### Writing

Passive, impersonal voice is used; the change is the focus, not the developer. Factual, direct technical wording is written. No emoji or emoji-like symbols appear anywhere. No em or en dashes are used; hyphens, colons, or semicolons are used instead. "I" or "we" is not used as the subject of the developer's actions.

### Workspace Rules

RULES.md or cstate/rules.json is read before making changes. Rule-sounding statements (should, must, always, never) are saved to rules immediately, before committing. Rules covering code style, commit conventions, test requirements, branch rules, and CI watch and promotion rules are applied. Secrets, tokens, or private data are not put in rules files. Rules are not skipped before editing.

### Tech Debt

The repository is inspected for TODO/FIXME markers, dependency age, test coverage, and CI failures. Each item is recorded with evidence (file path, command output, link). Items are scored: Impact (1-5), Risk (1-5), Effort (1-5). Priority is calculated as (Impact + Risk) x (6 - Effort). Items are not recorded without evidence. Items are not prioritized without scoring impact, risk, and effort.

### Independent Ideas

Project-specific improvements beyond the stated request are generated. Worthwhile ideas that advance the user's objective are implemented. Examples are treated as starting points for additional ideas. Independent ideas do not contradict making the smallest complete change. Ideas outside the user's authorized scope are not implemented.

### Error Docs

Failures are fixed from current, verifiable sources instead of memory. The exact error text, tool or library name, and installed version are searched. Official documentation for the exact version in use is opened before editing. Only the root cause is fixed, not symptoms. The exact failing command is re-run to verify. Up to three distinct fix attempts are made per error; after that, the failure is reported.

### Credential Safety

Staged, unstaged, and untracked files are inspected for secrets before pushing. Commits being pushed are checked, not only the current working tree. Repository-approved secret scanners are used and full results are reviewed. Repository secrets are used for authenticated steps; credentials are never inlined. API keys, access tokens, passwords, connection strings, or private keys are never committed. Credentials are not inlined in workflow files or logs. Secrets are not pushed to any remote repository.

### Deploy Checklist

Every checklist item has evidence for the exact commit. The passing SHA is confirmed to equal the development branch head. CI status for the exact SHA is verified before promoting. A rollback plan is verified. Production is not promoted without explicit human verification. Changes are not deployed without verifying CI passed for the exact commit.

## Always-on skills (defaults)

- criticalThinking - question user premise; verify before coding

## Skills (load strictly on demand)

Rule-like skills above are applied to every task and are not listed here. No other skill is always-on. Run `devsk skills` to list all skills with triggers. Run `devsk skill suggest <project description>` to get skill recommendations for your task. Load the matching skills/<name>.json BEFORE writing any code.

| Skill | Trigger |
|-------|---------|
| androidDev | native Android app development |
| architecture | designing a new system, service, API, or component |
| bitzzdev | managed bitzzdev repository work (personal, MUST USE when bitzzdev/bitzzzdev/cli auth detected) |
| debug | bug fix, debugging, diagnosing failures, or resolving incorrect behavior |
| deepResearch | reconstruct feature behavior from a repository before porting or adapting |
| docs | write docs for a feature, API, or project |
| goalExecution | long coding tasks across retries, waits, and context changes |
| incidentResponse | production outage, urgent alerts, status updates during an incident, postmortems |
| irisShader | create, build, edit, or debug Minecraft shaderpacks |
| productionReady | user asks for release readiness or a release audit |
| seo | public website intended to rank in search |
| skillCreator | creating, editing, testing, or packaging a skill |
| standup | daily standup or progress summary |
| threejs | build Three.js/WebGL award-style websites |
| webAppLayoutCheck | web app, website, or UI layout implemented or changed |

## Rules (cstate/rules.json)

Workspace-specific rules are tracked in cstate/rules.json. Add rule-sounding statements (should/must/always/never) immediately.

## State (cstate/)

- cstate/progress.json - current phase, checkpoints, active skills, last commit, CI status
- cstate/issues.json - open and resolved issues
- cstate/rules.json - workspace rules

## Skill loading is required

A trigger match is not proof the skill was read. Open the matching skills/<name>.json in full and follow its rules. Re-read at checkpoints: before each phase, after ~10 tool calls, after any failure, before committing/pushing, before prod promotion, after resume/harness switch.

## Skill lookup

Run `devsk skills` to list all skills with triggers.
Run `devsk skill <name>` to read a specific skill's JSON content.
Run `devsk skill suggest <project description>` to get skill recommendations for your task.

-- END --
