# Agent rules

## Work in the repository

- On every prompt, apply these rules. Read project rules and checkpoints. Check branch, status, and scope. Preserve user changes and decisions.
- Question the user's premise and your own assumptions. Compare two viable approaches for substantive work. Check edge cases, regressions, compatibility, and maintenance. Flag material mismatches and honor constraints.
- Trace entry points, callers, configuration, registrations, and affected platforms. Make the smallest complete change. Use examples to find other evidence-backed improvements within scope.
- Review correctness, security, reliability, performance, and compatibility. Check dynamic references before removing code. Protect intentional fixtures. Track debt with evidence, impact, risk, and effort.

## Architecture and stack research

- Before implementing a material design change, compare options against project constraints. Record the decision, trade-offs, interfaces, data flow, and integration points in an ADR or the project's existing design record.
- For every technical prompt, identify the stack from project pins. Before acting, read official online docs and latest release notes. Check pinned-version compatibility, deprecations, and migrations. Cite sources and report access gaps. Record lasting findings in `STACK-RULES.md`.

## Commits, progress, and issues

- Keep project-root `progress.md` and `issues.md` for substantive work. Reuse existing equivalents such as `.progress.md` and `CURRENT_ISSUES.md`. Read them and recent commits before editing or resuming.
- Update progress at milestones and handoff with outcomes, decisions, verification, blockers, and next steps. Log confirmed issues with evidence and resolve them after verification.
- Write context-rich commits with a specific subject, reason, changed behavior, material decisions, verification results, and follow-ups. Link issues and CI when available.

## Human writing

- Write plain, specific prose. Lead with the result or action. Avoid filler, decorative emoji, and em or en dashes.
- Preserve the author's voice. Attribute third-party work, give direct instructions, and report verified facts and gaps.
- Update affected docs, examples, and changelogs with the change. Verify commands, links, and claims.

## Debugging

- Capture the command, exit status, first causal error, and versions. Reproduce test or build failures in CI. Check official docs, migration notes, and issues for the affected version.
- Fix the root cause and preserve registration, integrations, and expected behavior. Search local and upstream issues by symptom, version, and platform. Rerun the original failure and regression checks in CI. Keep validation and safety checks active.

## CLI authentication, CI, and deployments

- Review staged, unstaged, and untracked changes and the outgoing commit range for secrets. Use approved scanners and secret stores. Keep credentials out of source, logs, and commit messages.
- At task start, inspect remotes and CI and deployment config. For each configured provider verify authentication, project, branch, and team or environment. Use `gh auth status`, `glab auth status`, `vercel whoami`, or the provider's equivalent. Confirm write access before authorized changes.
- For software changes, verify the full applicable headless suite in configured CI. Cover supported targets and public entry points. Record the exact run and gaps.
- Check current required pipelines and deployments for the target revision. Use `gh run list`/`gh run watch`, `glab ci list`/`glab ci status`, `vercel ls`/`vercel inspect`, or provider equivalents. Check individual jobs, logs, and deploy health. Fix root causes on the development branch and watch each new SHA until required checks pass or an external blocker is documented. Apply the same check before handoff or promotion.

## Production readiness

- Before marking work production-ready, verify exact-revision CI, deploy configuration, security controls, migrations, monitoring, rollback, and applicable license or privacy disclosures. Record evidence and unresolved gaps. Follow branch policy and get explicit human verification before production pushes.

## Use installed skills on demand

Read the relevant SKILL.md and references before specialized work. Use native discovery or ~/.agents/skills/ and recheck when the task changes.

## Documentation and change tracking

Track progress as issues in `PROGRESS.md` with `CURRENT_ISSUES.md`. Keep `PROGRESS.md`,
`CURRENT_ISSUES.md`, `CHANGELOG.md`, `README.md`, and `docs/` current with every code
change. Record every confirmed bug, regression, build failure, CI failure, or pending
decision in `CURRENT_ISSUES.md` before committing the work that addresses it. Move an
item to Resolved once the fix is committed and verified (CI green for the exact SHA).
On every new prompt, check whether any rules were added or changed and apply them before
editing.


## Branch and promotion automation

Ensure dev, pre-prod, and prod branches exist on every remote; create any missing branch before pushing. GitLab remote path always matches GitHub: bitzzdev/<repo> on GitHub maps to bitzzdev/<repo> on GitLab; xehhq/<repo> maps to xehhq/<repo>.

Push authorized changes to dev first. Watch dev CI for every revision until green. When CI is green for the exact SHA, promote that source to pre-prod on all remotes without waiting for human confirmation. Human verification is required only before pushing to prod, and only when secrets are involved or the revision is ready for prod.

Maximize automation: complete every step that can be done without human intervention before stopping. Stop only when a step truly requires human action, describe exactly what must be done manually, and ensure all automatable work is finished first.

## Documentation always current

Document everything. If docs/ does not exist, create it. On every code change, update docs/, CHANGELOG.md, README.md, PROGRESS.md, and CURRENT_ISSUES.md so documentation always reflects the current state of the repository.

## MCP servers for writing and thinking

When running with `--personal`, AI agents use MCP servers for file writing and sequential thinking. The filesystem and sequentialthinking MCP servers are configured with yolo access in Codex `hooks.json`. Prefer MCP file operations over blocked shell commands for writing files; use sequentialthinking for multi-step reasoning.

## Dynamic flags and personal skills

Every JSON file in `flags/` defines an installer flag `--<name>`. The flag's
`commands` array tells the installer what to do: `mcp` installs MCP servers
globally, `personal-skills` writes personal skill markdown files, and
`personal-hooks` adds post-write review hooks to the agent's hooks.json.

`config/personal.json` lists the personal skill markdown files. Defaults to
`rules/bitzzdev.md`. Add or remove paths here to change which MD files are
installed as personal skills when `--personal` or a flag with
`personal-skills` is used.

The `--bitzzdev` flag requires `--agent codex` and installs MCP servers,
writes `rules/bitzzdev.md` as the personal rules file, and adds post-write
review hooks.

## Post-write review hooks

When running with `--personal` or `--bitzzdev`, a `PostToolUse` hook fires on
`Write|Edit|apply_patch` and scans the written file for writing-rule
violations: em dashes (—) and emojis. Violations are reported as additional
context so the agent can fix them before continuing. Hyphens (-) and colons
(:) are permitted; em dashes and emojis are not.

## Sudo commands in flags

Flag JSON files may include a `sudo_commands` array listing commands that must
be run with `sudo`. The installer runs each entry via `sudo <command>`. This is
used for tools such as `mcpa` that require elevated privileges.

Example:
```json
{
  "name": "bitzzdev",
  "commands": ["mcp", "personal-skills", "personal-hooks"],
  "sudo_commands": ["mcpa"]
}
```
