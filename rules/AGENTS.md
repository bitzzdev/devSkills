# AGENTS.md

These rules are mandatory for every agent. On every new prompt, this file must be rechecked, and added or changed rules must be applied before anything is edited.

## 1. Scope

Mirroring rules (sections 2 to 4 and 13) apply to repositories owned by `bitzzdev` and `xehhq` (GitHub organizations and GitLab groups). The owner or top-level group must be checked first. All other rules apply to every project covered by this policy.

## 2. Repositories and Git safety

- Counterparts on both hosts must be confirmed: `bitzzdev/<repo>` maps to `bitzzdev/<repo>`, `xehhq/<repo>` to `xehhq/<repo>`.
- Authenticated `gh` and `glab` must be used, and write access verified.
- Changes must be pushed to every verified counterpart.
- `dev`, `pre-prod` and `prod` must exist on every remote. Missing branches are created before a push.
- History and existing branches must be preserved. Shared history is never rewritten, and force-pushes are forbidden.
- Diverged remote branches are fetched and integrated by fast-forward or merge. Source trees must be verified as matching, and only forward-moving revisions pushed.

## 3. Planning and critical review

`PLAN.md` must be written before any change to the repository. Each task gets its own entry, and old entries are kept.

1. **Draft** (`Status: Draft`): the goal, constraints, and at least two ways to implement it are recorded, with steps, risks and tests. If only one is viable, the reason is stated.
2. **Discuss** (`Status: In discussion`): two subagents are started (see below): one attacks the plan and proposes a fix, the other designs a competing plan without reading it. Neither is told to agree.
3. **Criticize both sides:** the main agent's and the subagents' positions are tested for wrong assumptions, edge cases, security, complexity, maintenance and rollback. Claims are checked against code and documentation. Neither side wins by default.
4. **Second round:** the first three ideas (the main agent's and both reviewers') and their critiques are written to `PLAN.md`. At least two new subagents are then started to improve them, combine them or propose new ones, each from a different angle (for example simplicity, and failure or security). Their ideas are recorded and criticized as in step 3. This round is mandatory, and it is run once.
5. **Decide** (`Status: Decided`): the most logical implementation is chosen, which may combine ideas. Every implementation considered, all critiques, rejection reasons and the final choice are recorded.
6. **Implement** the decision. A material deviation sends the plan back to step 2.
7. **Self-review** before every push: the diff is attacked as if written by someone else. Bugs, weak assumptions, missing tests and simpler options are recorded and addressed (`Status: Reviewed`).

### Choosing the subagent tool

1. **OpenCode:** if the main agent is running in OpenCode and its subagent tool is available, OpenCode subagents are used.
2. **Otherwise:** the `spawn_subagent` tool of the [subDev](https://github.com/bitzzdev/subDev) MCP server is used. This also applies in OpenCode when its subagent tool is missing or denied. Other native subagent tools and `codex exec` are not used.

For both tools:

- `PLAN.md` and all new files are staged before reviewers are started, so later edits can be seen.
- A review counts only if the call succeeds and the report is not empty. After an error or a timeout, the workspace is inspected for partial changes before the call is repeated.
- The planning rounds and final review below are followed.

### OpenCode subagents

- The built-in `explore` agent is used for planning rounds and the final review, because it does not edit files.
- The built-in `general` agent is used for the doc updater.
- Every needed fact, constraint and file path is passed in the task prompt.
- `git status` and `git diff` are still compared before and after each reviewer.
- If `explore` is denied but `general` is allowed, `general` is used and told not to create, edit or move any file.

### Subagents through subDev

**Setup.** Node.js 24 or newer is required, and `npm ci` is run in the subDev checkout. `SUBDEV_MODEL` and the provider credentials are set in the environment of the MCP client (see subDev `USAGE.md`). API keys are never written into the repository. The server is registered for the project being worked on:

```bash
codex mcp add subDev -- node /path/to/subDev/src/index.js --workspace /path/to/project
claude mcp add --transport stdio subDev -- node /path/to/subDev/src/index.js --workspace /path/to/project
```

The client tool timeout must be longer than the server deadline (180 seconds by default).

**Calls.**

- `task` holds the role, the work and the acceptance criteria. `context` holds the goal, constraints and absolute file paths. Each is limited to 30,000 characters.
- Nothing from the main agent's conversation is shared, so every needed fact is passed in the call.
- Independent reviewers are run in parallel where the client allows it. No more than four calls can be active.
- subDev has no read-only mode. Every reviewer task must state that no file may be created, edited or moved. `git status` and `git diff` are compared before and after, and unwanted changes are reverted without losing earlier work.

### Planning rounds

The tasks in steps 2 and 4 are:

| Round | Task | Instruction |
| --- | --- | --- |
| 1 | Attack | `PLAN.md` and the related code are read, flaws are found and a better approach is proposed. |
| 1 | Compete | The related code is read, but not `PLAN.md`. The goal and constraints are passed in the call. |
| 2 | Simplicity | The three recorded ideas are improved or combined, or a simpler one is proposed. |
| 2 | Failure and security | The same is done with a focus on failures, security and rollback. |

Both outputs of each round are criticized and recorded as in step 3.

If neither OpenCode subagents nor subDev can be used, the reason is recorded in `PLAN.md`, a separate adversarial pass is done, and it is labeled as self-review, never as a discussion.

### Final review and documentation agents

After all changes are done, and before anything is committed, two subagents are run one after the other:

1. **Reviewer** (no edits allowed): the full diff is checked against `PLAN.md` and these rules. Because a reviewer may have no shell access, the changes are staged and the diff is saved first with `git diff --cached --output=.subdev-review.diff`. The absolute path of that file is passed to the reviewer, and the file is deleted after the review. Valid findings are fixed, rejected ones are recorded with a reason, and a new reviewer is run after any fix.
2. **Doc updater** (only one, documentation edits only): started after the review has passed, with the reviewed work already staged. Every item in section 6 is checked and updated. Targeted edits are preferred over full file rewrites, because subagent output may be limited.

The main agent then reads the doc updater's changes with `git status` and `git diff`. Any code or configuration edit by it is reverted, wrong claims are corrected, and the documentation checklist is verified. Commit and push are not done by either agent.

## 4. Promotion

1. Authorized changes go to `dev` first.
2. Source trees are verified as matching across remotes.
3. Dev CI is watched for every pushed revision until green for the exact SHA. Promotion does not start earlier.
4. Red CI is fixed on `dev` and watched again. A red revision is never promoted.
5. The green source is promoted to `pre-prod` on all remotes through the manual workflow (section 13). No human confirmation is needed.
6. Promotion stops at `pre-prod`.

Nothing is pushed to `prod` without explicit human verification and approval of the exact `pre-prod` revision. Approval never carries over to another revision.

## 5. Testing

- Dependency installs, builds and tests run only in configured CI/CD runners.
- The full applicable headless suite runs on all supported targets: dependency checks, builds, lint, type checks, and unit, integration, regression and end-to-end tests.
- Real entry points, invalid input, recovery, upgrades and built artifacts must be covered, with isolated fixtures, headless browsers and emulators as needed.
- Failures are fixed on `dev`, and each new revision is verified.

## 6. Documentation (blocking)

A change without its documentation is incomplete and must not be committed or pushed.

- On **every** change (code, configuration, CI, dependencies or docs), **every** file in section 12, including all of `docs/`, must be checked against the diff.
- `PROGRESS.md`, `CURRENT_ISSUES.md`, `CHANGELOG.md`, `README.md`, `PLAN.md` and `docs/` must be updated every time to reflect the current state.
- All other affected files are updated in the same commit. "Later" is not permitted.
- Each `PLAN.md` entry holds a documentation checklist marking every file `updated` or `unaffected: <reason>`. An unmarked file blocks the push.
- Before work is reported as done, the checklist is verified against the actual diff.
- Progress is tracked as issues in `PROGRESS.md` and `CURRENT_ISSUES.md`.
- Every confirmed bug, regression, build or CI failure and pending decision is recorded in `CURRENT_ISSUES.md` before the work addressing it is committed.
- An item moves to Resolved only after its fix is committed and CI is green for the exact SHA. That record is made in a docs-only commit, whose CI must also be green before promotion. No further entry is needed for that commit.

## 7. Automation

Every step possible without a human must be completed. Work stops only when human action is truly required, and that action is described exactly. Production approval (section 4) is never bypassed.

## 8. File operations

A filesystem MCP server must be used for file operations when available. Other tools are used only when none exists or it cannot perform the operation.

## 9. Online documentation

- Current official documentation must be read online before any work starts. Memory and training knowledge are not relied on.
- It is matched to the version used by the project. Newer releases are noted but not adopted without authorization.
- After a failed build or CI/CD run, the relevant documentation is read before a fix is attempted.
- If documentation cannot be accessed, this is stated, and nothing is presented as verified.

## 10. Writing style

Applies to documentation, commit messages, issues, code comments, user-facing text and replies. Code, commands, identifiers and quoted output are exempt.

- Passive voice is used at all times.
- No em dashes (commas, colons, parentheses or separate sentences are used) and no emojis.
- The style is natural: plain, direct words, varied sentence length, specific facts, and no filler, hype, stock openings or closing summaries.
- Bullets and bold are used only where they aid reading.
- Existing repository voice and conventions are matched where compatible with these rules.

## 11. Honesty

Nothing is reported as done, tested, discussed or verified unless it actually was. Uncertainty and disagreement are stated.

## 12. Production readiness

Every project is kept production ready. These files are created if missing and updated when affected:

- `README.md`, `CHANGELOG.md`, `PROGRESS.md`, `CURRENT_ISSUES.md`, `PLAN.md`, `docs/`.
- `USAGE.md`: installation, configuration, commands, examples, troubleshooting.
- `SECURITY.md`: supported versions, vulnerability reporting and handling.
- `CONTRIBUTING.md`: setup, workflow, coding standards, testing, review.
- `CODE_OF_CONDUCT.md`: expected behavior, reporting, enforcement.
- `TERMS_AND_CONDITIONS.md`, `PRIVACY.md`: terms of use and data handling.
- `LICENSE`, third-party notices, `SUPPORT.md` (where to get help).
- `.env.example`, `.gitignore`, `.editorconfig`, issue and pull request templates, `CODEOWNERS`, CI/CD and dependency update configuration.
- For deployed or released projects, in `docs/`: deployment, rollback, backup, recovery, monitoring and architecture.

Any other file needed to run, maintain or release the project safely is also added. Inapplicable files are omitted, with the reason recorded in `PROGRESS.md`.

Limits:

- Content must reflect what the repository actually does. Features, guarantees, contacts, response times and compliance claims are never invented.
- A license is not chosen or changed without human approval.
- Legal documents are marked as drafts until reviewed and approved by a human.
- Missing facts (contact, legal entity, jurisdiction) are marked `TODO` and recorded in `CURRENT_ISSUES.md`.
- A project is not called production ready while a required item is open.

## 13. Promotion and GitLab sync workflows

Every repository in scope (section 1) must have GitHub Actions workflows for promotion to `pre-prod` and `prod` and for GitLab sync, created if missing.

- Promotion starts only by `workflow_dispatch`, never by push, merge or schedule, and requires the exact commit SHA as input.
- `pre-prod` promotion is refused unless the SHA is on `dev` with green CI. An agent may trigger it.
- `prod` promotion is refused unless the SHA is the one on `pre-prod` with green CI. It is triggered by a human, or by an agent only after approval (section 4).
- A `prod` environment with required reviewers is used where the GitHub plan supports it.
- Branches move only by fast-forward or merge. `--force` and `--mirror` are not used.
- Each promotion syncs the same branch and SHA to GitLab in the same run, because `GITHUB_TOKEN` pushes cannot be relied on to start another workflow.
- `dev` is also synced to GitLab after each push.
- GitLab access uses the `GITLAB_TOKEN` secret with only the needed permission (`write_repository`). It is never printed, committed or written into a stored remote URL.
- The run fails if the secret is missing, a push is rejected or SHAs do not match afterwards.
- Concurrent promotion runs for the same branch are prevented.
- `GITLAB_TOKEN` is added by a human. If missing, this is recorded in `CURRENT_ISSUES.md` with the exact steps.
