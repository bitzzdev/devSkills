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

## Always-on skills (defaults)

- criticalThinking - question user premise; verify before coding

## Skills (load strictly on demand)

No other skill is always-on. Run `devsk skills` to list all skills with triggers. Run `devsk skill suggest <description>` to get skill recommendations for your task. Load the matching skills/<name>.json and read only what applies.

| Skill | Trigger |
|-------|---------|
| simplicity | coding, reviewing, or refactoring code |
| androidDev | native Android app development |
| architecture | designing a new system, service, API, or component |
| bitzzdev | managed bitzzdev repository work (personal, MUST USE when user is bitzzdev) |
| credentialSafety | before commits, pushes, releases |
| criticalThinking | question user premise; verify before coding (always-on default) |
| deepResearch | reconstruct feature from repo before porting |
| deployChecklist | before deploy, release, or production promotion |
| docs | write docs for a feature, API, or project |
| errorDocs | every build/compile/syntax/lint/install/test/CI failure |
| seo | public website for search ranking |
| writing | every substantive task and all project-facing text |
| incidentResponse | outage, urgent alert, status update, postmortem |
| independentIdeas | every task |
| irisShader | Minecraft Iris/OptiFine shaderpacks |
| goalExecution | long tasks across retries, waits, context changes |
| ponytail | every coding task |
| productionReady | user asks for release readiness or audit |
| skillCreator | create, edit, test, or package a skill |
| standup | daily standup or progress summary |
| techDebt | code health reviews, refactoring priorities |
| threejs | Three.js/WebGL award-style sites |
| webAppLayoutCheck | web app or UI layout implemented or changed |
| workspaceRules | every substantive task |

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
Run `devsk skill suggest <description>` to get skill recommendations for your task.

-- END --
