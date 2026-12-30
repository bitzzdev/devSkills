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
2. **Discuss** (`Status: In discussion`): a subagent is started to challenge the plan. It is told to find flaws and propose alternatives, not to agree.
3. **Criticize both sides:** the main agent's and the subagent's positions are tested for wrong assumptions, edge cases, security, complexity, maintenance and rollback. Claims are checked against code and documentation. Neither side wins by default.
4. **Decide** (`Status: Decided`): the most logical implementation is chosen, which may combine ideas. Every implementation considered, both critiques, rejection reasons and the final choice are recorded.
5. **Implement** the decision. A material deviation sends the plan back to step 2.
6. **Self-review** before every push: the diff is attacked as if written by someone else. Bugs, weak assumptions, missing tests and simpler options are recorded and addressed (`Status: Reviewed`).

If no subagent can be started, this is recorded in `PLAN.md`, a separate adversarial pass is done, and it is labeled as self-review, never as a discussion.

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
