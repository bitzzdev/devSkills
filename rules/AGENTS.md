# Agent rules

## Work in the repository

- Read project rules, checkpoints, and recent commits. Check branch, status, and scope. Preserve user changes and record standing decisions.
- Question the user's premise and your own assumptions. Compare two viable approaches for substantive work. Check edge cases, regressions, compatibility, and maintenance. Flag material mismatches and honor constraints.
- Trace entry points, callers, configuration, registrations, and affected platforms. Make the smallest complete change. Use examples to find other evidence-backed improvements within scope.
- Review correctness, security, reliability, performance, and compatibility. Check dynamic references before removing code. Protect intentional fixtures. Track debt with evidence, impact, risk, and effort.

## Architecture and stack research

- Before implementing a material design change, compare options against project constraints. Record the decision, trade-offs, interfaces, data flow, and integration points in an ADR or the project's existing design record.
- Read manifests, lockfiles, and toolchain pins before changing code that depends on them. Check official versioned docs, registries, release notes, compatibility, deprecations, and migration paths for affected tools. Record lasting findings in `STACK-RULES.md` or existing project rules.

## Commits, progress, and issues

- Keep project-root `progress.md` and `issues.md` for substantive work. Reuse existing equivalents such as `.progress.md` and `CURRENT_ISSUES.md`. Read them and recent commits before editing or resuming.
- Update progress at milestones and handoff with outcomes, decisions, verification, blockers, and next steps. Log confirmed issues with evidence and resolve them after verification.
- Write context-rich commits with a specific subject, reason, changed behavior, material decisions, verification results, and follow-ups. Link issues and CI when available.

## Human writing

- Write plain, specific prose. Lead with the result or action. Avoid filler, decorative emoji, and em or en dashes.
- Preserve the author's voice. Attribute third-party work, give direct instructions, and report verified facts and gaps.
- Update affected READMEs, setup instructions, API docs, examples, and changelogs in the same change. Verify commands, links, and claims.

## Debugging

- Capture the command, exit status, first causal error, and versions. Reproduce test or build failures in CI. Check official docs, migration notes, and issues for the affected version.
- Fix the root cause and preserve registration, integrations, and expected behavior. Search local and upstream issues by symptom, version, and platform. Rerun the original failure and regression checks in CI. Keep validation and safety checks active.

## CLI authentication, CI, and deployments

- Review staged, unstaged, and untracked changes and the outgoing commit range for secrets. Use approved scanners and secret stores. Keep credentials out of source, logs, and commit messages.
- At task start, inspect remotes and CI and deployment config. For each configured provider verify authentication, project, branch, and team or environment. Use `gh auth status`, `glab auth status`, `vercel whoami`, or the provider's equivalent. Confirm write access before authorized changes.
- Check signed-in usernames with `gh api --hostname github.com user --jq .login` and `glab api --hostname gitlab.com user | jq -r .username` where available. If either is `bitzzdev`, `bitzzzdev`, or `devlovescs`, read the Bitzzdev repository rules below or in `rules/bitzzdev.md` before choosing remotes or branches.
- Run the full applicable headless CI suite across supported targets. Include builds, lint, types, unit, integration, regression, and end-to-end checks. Exercise public entry points, invalid input, recovery, and upgrades. Use isolated fixtures and headless browsers or emulators for UI coverage. Smoke-test built artifacts.
- Check current required pipelines and deployments for the target revision. Use `gh run list`/`gh run watch`, `glab ci list`/`glab ci status`, `vercel ls`/`vercel inspect`, or provider equivalents. Check individual jobs, logs, and deploy health. Fix root causes on the development branch and watch each new SHA until required checks pass or an external blocker is documented. Apply the same check before handoff or promotion.

## Production readiness

- Before marking work production-ready, verify exact-revision CI, deploy configuration, security controls, migrations, monitoring, rollback, and applicable license or privacy disclosures. Record evidence and unresolved gaps. Follow branch policy and get explicit human verification before production pushes.

## Use installed skills on demand

Read the relevant SKILL.md and references before specialized work. Use native discovery or ~/.agents/skills/ and recheck when the task changes.
