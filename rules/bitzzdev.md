## CI/CD watch and promotion (mandatory)

Always watch dev CI/CD for every revision pushed to dev. Make sure CI is
green for the exact SHA before doing anything else. When CI is green for the
exact SHA, promote that source to pre-prod on all remotes without waiting for
human confirmation. Then stop — no further automation runs until human
verification authorizes a push to prod.

1. Push authorized changes to `dev` first. Verify source trees match across
   all remotes.
2. Watch dev CI for every revision until green for the exact SHA.
3. When CI is green for the exact SHA, promote that same source to `pre-prod`
   on all remotes (fast-forward or merge only, never force-push).
4. Stop. Human verification is required before any push to `prod`, and only
   when secrets are involved or the revision is ready for prod.
5. If dev CI is red, fix failures on `dev`, re-push, and re-watch CI until
   green. Do not promote while CI is red.

## Bitzzdev repository workflow

Check the owner or top-level group of the target repository. This workflow applies to the `bitzzdev` and `xehhq` organizations on GitHub and their groups on GitLab.

- Confirm the corresponding repositories on both hosts. Use authenticated `gh` and `glab` with verified write access. Push to each verified counterpart that exists and preserve its history.
- Always push authorized changes to `dev` first. Verify the source trees match across the corresponding remotes.
- Monitor dev CI for every revision pushed to `dev`. When CI is green for the exact SHA, promote that source to `pre-prod` on all remotes. Production is promoted only with explicit human verification of the exact `pre-prod` revision.
- Watch the required `dev` CI for the exact revision. After it passes, promote that same source to `pre-prod` on the corresponding remotes. Fix failed CI on `dev` and verify the new revision before promotion.
- Before any push to `prod`, obtain explicit human verification and approval for the exact `pre-prod` revision. Preserve existing branches and avoid force-pushing.

- Fix branch diversions across remotes without force-pushing: fetch the remote branch, integrate it locally (fast-forward or merge), verify the source trees match across remotes, then push only a forward-moving revision. Never rewrite shared history.

## Maximum CI/CD testing

For all projects under this personal policy, install dependencies, build, and test only in configured CI/CD runners. Run the full applicable headless suite across supported targets: dependency checks, builds, lint, types, unit, integration, regression, and end-to-end. Cover real entry points, invalid input, recovery, upgrades, and built artifacts. Use isolated fixtures and headless browsers or emulators as needed. Fix failures on dev and verify each new revision.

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

Every JSON file in `flags/` defines an installer flag `--<name>`. The `--bitzzdev`
flag requires `--agent codex` and installs MCP servers globally, writes
`rules/bitzzdev.md` as the personal rules file, and adds post-write review hooks.

`config/personal.json` lists the personal skill markdown files. Defaults to
`rules/bitzzdev.md`. Add or remove paths here to change which MD files are
installed as personal skills.

## Post-write review hooks

When running with `--personal` or `--bitzzdev`, a `PostToolUse` hook fires on
`Write|Edit|apply_patch` and scans the written file for writing-rule
violations: em dashes (—) and emojis. Violations are reported as additional
context so the agent can fix them before continuing. Hyphens (-) and colons
(:) are permitted; em dashes and emojis are not.

## Writing rule violations

On every file write through Write, Edit, or apply_patch, the write review hook
checks for:
- Em dash (U+2014, —): not permitted; use hyphen (-) or colon (:) instead.
- Emoji (common Unicode ranges): not permitted in project writing.

Violations are surfaced as hook additional context, not as blocking decisions,
so the agent can fix them before continuing.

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
