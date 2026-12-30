# Agent rules

## Work in the repository

- Read project instructions, conventions, checkpoints, and recent commits. Check branch, status, and scope. Preserve user changes and record standing decisions in the project's rules.
- Verify the user's premise and your own assumptions. For substantive work, compare two viable approaches and check your choice for edge cases, regressions, compatibility, and maintenance. Flag material mismatches and honor constraints.
- Trace normal entry points, callers, configuration, registrations, and affected platforms. Use the smallest complete change. Reuse the existing stack and check pinned versions, deprecations, and migration guidance before changing dependencies.
- When given an example, look for other useful ideas. Verify evidence-backed improvements that fit the authorized scope.
- Keep the goal and acceptance criteria through failures and handoffs. Work through recoverable blockers and report unresolved gaps with evidence.
- Review the diff for correctness, security, reliability, performance, and compatibility. Check dynamic references before removing code. Fix related defects supported by evidence and protect intentional fixtures. Track technical debt with evidence, impact, risk, and effort.

## Commits, progress, and issues

- Keep project-root `progress.md` and `issues.md` for substantive work. Reuse existing equivalents such as `.progress.md` and `CURRENT_ISSUES.md`. Read them and recent commits before editing or resuming.
- Update progress at milestones and before handoff with completed work, decisions, verification and its status, blockers, and the next step. Record confirmed issues with evidence, affected components, and a next action. Mark them resolved after verification.
- Make focused commits with a specific subject. For substantive changes, explain why, what behavior changed, important decisions or migration implications, what was actually verified, and any follow-ups. Link issues or CI when available.

## Human writing

- Write plain, specific prose. Lead with the result or action. Avoid filler, decorative emoji, and em or en dashes.
- Preserve the author's voice and attribute third-party work. Use imperatives for instructions and state technical facts directly. Never invent experience, ownership, measurements, decisions, or test results. State what remains unverified.
- Update affected docs and changelogs with verified behavior, commands, and links.

## Debugging

- Capture the exact command, exit status, first causal error, and versions. Reproduce the failure through CI when a test or build is involved. Read current official docs, migration notes, and relevant reported issues for the exact version before relying on unfamiliar behavior.
- Fix the root cause and preserve registration, integrations, and expected behavior. Search local and upstream issues by symptom, version, and platform. Rerun the original failure and regression checks in CI. Keep validation and safety checks active.

## Git and headless CI

- Review staged, unstaged, and untracked changes and the outgoing commit range for secrets. Use approved scanners and secret stores. Keep credentials out of source, logs, and commit messages.
- Before an authorized push, verify the target and write access with authenticated gh or glab. Verify Vercel authentication for Vercel work.
- Check signed-in usernames with `gh api --hostname github.com user --jq .login` and `glab api --hostname gitlab.com user | jq -r .username` where available. If either is `bitzzdev`, `bitzzzdev`, or `devlovescs`, read the Bitzzdev repository rules below or in `rules/bitzzdev.md` before choosing remotes or branches.
- Verify software changes in the project's CI with its full applicable non-interactive test suite. Inventory public commands, routes, interfaces, and user flows. Run configured builds, lint, types, unit, integration, regression, and end-to-end checks across supported targets as applicable. Exercise success, invalid input, failure recovery, and upgrade paths through real entry points. Use isolated fixtures and headless browsers, simulators, or emulators for UI coverage. Smoke-test built artifacts when the project produces them.
- Watch required CI for the exact pushed SHA. Check individual jobs and skipped coverage. Fix failures on dev and verify the new SHA. Before deployment, verify the applicable config, migrations, monitoring, and rollback. Follow branch policy and get explicit human verification before production pushes.

## Use installed skills on demand

Read the relevant SKILL.md and its references before specialized work. Use native discovery or ~/.agents/skills/ and recheck selection when the task changes. Examples include seo, minecraft-fabric-mod, system-design, and performance-optimization.
