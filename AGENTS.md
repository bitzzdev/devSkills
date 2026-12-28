# AGENTS.md - Baseline Rules & Skill Index

## Baseline rules (always on, enforced by devsk verify + git hooks)

- IF code/config changes -> code-review your own diff before committing.
- IF command fails -> error-docs-lookup, search exact error, open versioned docs, fix root cause.
- IF writing text -> human-writing: passive, impersonal, no emoji, no em/en dashes.
- IF user statement is a rule (should/must/always/never) -> save to RULES.md before committing.
- IF starting in git repo -> read context-rich-commits checkpoint + latest history first.
- IF pushing -> verify gh/glab bitzzdev write access; identity bitzzdev <bitzzdev@gmail.com>; push dev via gh (GitHub) and glab (GitLab).
- IF dev CI green -> promote dev -> pre-prod on all remotes, sync every branch (dev, pre-prod, prod, main).
- IF dev CI red -> fix until green, re-push to dev, re-watch CI; loop until green.
- IF pre-prod -> prod -> explicit human verification only, never automatic.
- CI: run fast local checks (devsk verify, scan.py, unit tests) before committing; GitHub Actions on dev is authoritative.

## Skills (load strictly on demand)

No skill is always-on. Run `devsk skills` to list all skills with triggers. Load the matching SKILL.md and read only what applies.

| Skill | Trigger |
|-------|---------|
| architecture | Tech choice or ADR |
| android-app-dev | Native Android app (Kotlin/Java, Compose/View) |
| bitzzdev | Managed bitzzdev repo (personal, MUST USE) |
| credential-safety | Before commits/pushes/releases |
| deep-research | Reconstruct feature from repo before porting |
| deploy-checklist | Before deploy/release/production promotion |
| documentation | Write docs for feature/API/project |
| error-docs-lookup | Every build/compile/syntax/lint/install/test/CI failure |
| google-seo-skill | Public website for search ranking |
| human-writing | Every substantive task and all project-facing text |
| incident-response | Outage/urgent alert/status update/postmortem |
| independent-ideas | Every task |
| iris-shaderpack-dev | Minecraft Iris/OptiFine shaderpacks |
| minecraft | Fabric/Loom mods or Modrinth rules check |
| persistent-goal-execution | Long tasks across retries/waits/context changes |
| ponytail | Every coding task |
| production-ready | User asks for release readiness/audit |
| skill-creator | Create/edit/test/package a skill |
| stack | Code/dependency changes |
| standup | Daily standup/progress summary |
| tech-debt | Code health reviews/refactoring priorities |
| threejs-awwwards-site | Three.js/WebGL award-style sites |
| web-app | Verify layout across screens or replicate reference layout |
| workspace-rules | Every substantive task |

## Skill loading is required

A trigger match is not proof the skill was read. Open the matching SKILL.md in full and follow its rules. Re-read at checkpoints: before each phase, after ~10 tool calls, after any failure, before committing/pushing, before prod promotion, after resume/harness switch.

## Skill lookup

Run `devsk skills` to list all skills with their triggers. Use `devsk skill <name>` to read a specific SKILL.md.

-- END --
