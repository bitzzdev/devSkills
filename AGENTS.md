# AGENTS.md - Skill Router & Baseline Rules

## Baseline (always on, enforced by devsk verify + git hooks)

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

## Skills (load strictly on demand by trigger)

No skill is always-on. When a trigger matches, read the matching section below.

### karpathy-guidelines | Trigger: coding/reviewing/refactoring
- Least complex change that fully fixes the problem while preserving all behavior.
- Never delete a feature/file/route/test to get a green build. Add regression test.

### android-app-dev | Trigger: native Android app (Kotlin/Java, Compose/View)
- Pin AGP, Kotlin, Compose versions explicitly. Compose compiler ships separately since Kotlin 2.0.

### design | Trigger: tech choice or ADR (architecture/system-design)
- Create or evaluate an Architecture Decision Record. Record decision, alternatives, consequences.

### ci-cd | Trigger: build/test/watch CI/CD (ci-cd-build-only, maximum-testing, cli-cicd-test, ci-watch)
- CI on GitHub Actions on dev; never run builds/tests locally. Watch exact SHA; inspect every job.
- Green: promote dev->pre-prod on all remotes, sync all branches. Red: fix until green, loop.

### quality | Trigger: review change or test strategy (code-review, testing-strategy)
- Code review: logic right, safe, preserves behavior. Test strategy: map public behavior to automated coverage.

### context | Trigger: new/resumed session in git repo (context-rich-commits, context-search)
- Read latest checkpoint, history, branch, worktree before editing. Create checkpoint at session end.

### credential-safety | Trigger: before commits/pushes/releases
- Scan staged diff for secrets, tokens, keys. Never inline credentials. Use repository secrets.

### debug | Trigger: error/stack trace/build failure/unclear cause (debug-and-fix, issue-research, systematic-issue-sweep)
- Reproduce defect, inspect execution path, state root cause before editing. Search upstream issues + error docs first.

### deep-research | Trigger: reconstruct feature from repo before porting
- Read repo files, run ls, read package.json/equivalent. Build context from real state.

### deploy-checklist | Trigger: before deploy/release/production promotion
- Verify every item has evidence for the exact commit. Confirm passing SHA equals dev head.

### documentation | Trigger: write docs for feature/API/project
- Document real behavior only; verify commands, links, dependencies. Link from README.

### error-docs-lookup | Trigger: every build/compile/syntax/lint/install/test/runtime/CI failure
- Search exact versioned error. Open official versioned docs before editing. Never fix from memory.

### google-seo-skill | Trigger: public website for search ranking
- Apply Google's official SEO/AEO/GEO guidance.

### incident-response | Trigger: outage/urgent alert/status update/postmortem
- Triage, communicate, mitigate, document.

### independent-ideas | Trigger: every task
- Generate project-specific improvements; implement worthwhile ones within scope.

### iris-shaderpack-dev | Trigger: Minecraft Iris/OptiFine shaderpacks
- Develop and debug shaderpacks.

### minecraft | Trigger: Fabric/Loom mods or Modrinth rules check (minecraft-fabric-mod, modrinth-rules)
- Develop mods with Fabric/Loom. Check Modrinth Content Rules before publishing.

### parallel-agent-orchestration | Trigger: coordinate multiple agents in one SSH terminal
- Uses tmux, Zellij, or Screen.

### persistent-goal-execution | Trigger: long tasks across retries/waits/context changes
- Keeps agent focused on complete objective.

### ponytail | Trigger: every coding task
- Simple implementation, no dropped behavior/verification/integration. Root-cause fixes only.

### production-ready | Trigger: user asks for release readiness/audit
- Verify user-facing docs, support, FAQs, troubleshooting, terms, privacy, license.

### skill-creator | Trigger: create/edit/test/package a skill
- Create/improve/package skills; add validator, README catalog, changelog.

### stack | Trigger: code/dependency changes (stack-rules, base-package-tracker)
- Research versions, deprecations, replacements. Record in STACK-RULES.md or RULES.md.

### standup | Trigger: daily standup/progress summary
- Build from recent activity.

### tech-debt | Trigger: code health reviews/refactoring priorities
- Identify, categorize, prioritize technical debt.

### threejs-awwwards-site | Trigger: Three.js/WebGL award-style sites
- Scroll choreography and performance fallbacks.

### web-app | Trigger: verify layout across screens or replicate reference layout (web-app-layout-check, website-layout-replicator)
- Check mobile/tablet/desktop with Playwright MCP + Chromium. Recreate with project's own content.

### workspace-rules | Trigger: every substantive task
- Read/apply RULES.md before changes. Save rule-sounding statements to RULES.md immediately.

### bitzzdev | Trigger: managed bitzzdev repo (personal, MUST USE)
- GitHub: bitzzzdev, devlovescs (bitzzdev org write access). GitLab: bitzzzdev only (group owner).
- Push dev to github.com/bitzzdev/<repo> via gh and gitlab.com/bitzzdev/<repo> via glab.
- Green CI: promote dev->pre-prod on all remotes, sync all branches.

## Skill loading is required

A match is not proof it was read. Read the matching section in full. Re-read at checkpoints: before each phase, after ~10 tool calls, after any failure, before committing/pushing, before prod promotion, after resume/harness switch.

-- END --
