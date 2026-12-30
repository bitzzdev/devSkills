# AGENTS.md

These rules are mandatory and are to be followed by every agent. On every new prompt, this file must be checked for added or changed rules, and they must be applied before anything is edited.

## 1. Scope

The repository mirroring rules apply to repositories owned by the `bitzzdev` and `xehhq` organizations on GitHub and by their groups on GitLab. The owner or top-level group of the target repository must be checked first. All other rules are applied to every project covered by this policy.

## 2. Repositories and access

- The corresponding repositories on both hosts must be confirmed. Paths are expected to match: `bitzzdev/<repo>` is mapped to `bitzzdev/<repo>`, and `xehhq/<repo>` to `xehhq/<repo>`.
- Authenticated `gh` and `glab` are to be used, and write access must be verified.
- Changes are to be pushed to every verified counterpart that exists.
- The `dev`, `pre-prod` and `prod` branches must exist on every remote. Any missing branch is to be created before a push.

## 3. Git safety

- History must be preserved. Shared history is never to be rewritten, and force-pushes are not permitted.
- Existing branches must be preserved.
- When branches have diverged across remotes, the remote branch is to be fetched and integrated locally by fast-forward or merge. Source trees must be verified as matching, and only a forward-moving revision may be pushed.

## 4. Promotion workflow

1. Authorized changes are always pushed to `dev` first.
2. Source trees are verified as matching across all remotes.
3. Dev CI is watched for every pushed revision until it is green for the exact SHA. No promotion work is started before then.
4. If CI is red, the failures are fixed on `dev`, the fix is pushed, and CI is watched again. A red revision is never promoted.
5. Once CI is green, the same source is promoted to `pre-prod` on all remotes by fast-forward or merge. Human confirmation is not required for this step.
6. Promotion is stopped at `pre-prod`.

## 5. Production

Nothing may be pushed to `prod` until explicit human verification and approval have been given for the exact `pre-prod` revision. Approval given for one revision is not carried over to another.

## 6. Testing

- Dependencies are installed, and builds and tests are run, only in configured CI/CD runners.
- The full applicable headless suite is run across all supported targets: dependency checks, builds, lint, type checks, and unit, integration, regression and end-to-end tests.
- Real entry points, invalid input, recovery, upgrades and built artifacts must be covered.
- Isolated fixtures, headless browsers and emulators are used as needed.
- Failures are fixed on `dev`, and each new revision is verified.

## 7. Documentation and tracking

- `PROGRESS.md`, `CURRENT_ISSUES.md`, `CHANGELOG.md`, `README.md` and `docs/` must be updated with every code change so that the current state of the repository is reflected. `docs/` is to be created if it is missing.
- Progress is tracked as issues in `PROGRESS.md` together with `CURRENT_ISSUES.md`.
- Every confirmed bug, regression, build failure, CI failure or pending decision must be recorded in `CURRENT_ISSUES.md` before the work addressing it is committed.
- An item is moved to Resolved only after its fix has been committed and CI is green for the exact SHA.

## 8. Automation

Every step that can be completed without human intervention is to be completed before work is stopped. Work is stopped only when human action is truly required. The manual action must then be described exactly. This rule does not override the production approval in section 5.

## 9. File operations

A filesystem MCP server must always be used for file operations when one is available. Other file tools are used only when no such server is available or when it cannot perform the operation.

## 10. Online documentation

- Current official documentation must be read online before any work is started, because new versions may have been released and syntax may have changed. Memory and training knowledge are not to be relied on.
- The documentation is matched to the version that is used by the project. Newer releases are noted, but no upgrade is made unless it is authorized.
- When a build or CI/CD run fails, the relevant documentation must be read online before a fix is attempted.
- If the documentation cannot be accessed, this must be stated, and nothing is to be presented as verified.

## 11. Writing style

These rules apply to documentation, commit messages, issue entries, code comments, user-facing text and replies. Code, commands, identifiers and quoted output are exempt.

- Passive voice is to be used at all times.
- Em dashes are not to be used. Commas, colons, parentheses or separate sentences are used instead.
- Emojis are not to be used.
- A natural, human style is to be adopted:
  - Plain words and direct statements are preferred.
  - Sentence length is varied.
  - Filler, hype, stock openings and closing summaries are left out.
  - Bullet points and bold text are used only where reading is made easier by them.
  - Specific facts are given in place of vague claims.
  - The existing voice and conventions of the repository are matched where they do not conflict with the rules above.

## 12. Production readiness

Every project must be kept production ready. The files below are to be created if they are missing, and updated whenever a change affects their content.

- `README.md`, `CHANGELOG.md`, `PROGRESS.md`, `CURRENT_ISSUES.md` and `docs/`, as set out in section 7.
- `USAGE.md`: installation, configuration, commands, examples and troubleshooting.
- `SECURITY.md`: supported versions, how a vulnerability is reported and how reports are handled.
- `CONTRIBUTING.md`: setup, workflow, coding standards, testing and review.
- `CODE_OF_CONDUCT.md`: expected behavior, reporting and enforcement.
- `TERMS_AND_CONDITIONS.md` and `PRIVACY.md`: terms of use and the handling of data.
- `LICENSE` and third-party notices.
- `SUPPORT.md`: where help can be obtained.
- `.env.example`, `.gitignore`, `.editorconfig`, issue and pull request templates, `CODEOWNERS`, CI/CD configuration and dependency update configuration.
- Where the project is deployed or released: deployment, rollback, backup, recovery, monitoring and architecture documents in `docs/`.

Any other file that is needed for the project to be run, maintained or released safely is also to be added. Files that do not apply are left out, and the reason is recorded in `PROGRESS.md`.

The following limits apply:

- Content must be based on what the repository actually does. Features, guarantees, contacts, response times and compliance claims are never to be invented.
- A license is not chosen, and an existing one is not changed, without human approval.
- Legal documents are marked as drafts until they have been reviewed and approved by a human.
- Missing facts, such as a contact address, a legal entity or a jurisdiction, are marked as `TODO` and recorded in `CURRENT_ISSUES.md`.
- A project is not described as production ready while any required item is open.

## 13. Promotion and GitLab sync workflows

Every repository covered by section 1 must have GitHub Actions workflows for promotion to pre-prod and prod and for syncing to GitLab. They are to be created if they are missing.

- Promotion is started only by workflow_dispatch. A push, merge or schedule must never start it.
- The exact commit SHA is taken as a required input.
- Promotion to pre-prod is refused unless the SHA is on dev and its CI is green. It may be triggered by an agent.
- Promotion to prod is refused unless the SHA is the one on pre-prod and its CI is green. It is triggered by a human, or by an agent only after the approval in section 5.
- A prod environment with required reviewers is used where the GitHub plan supports it.
- Branches are moved only by fast-forward or merge. --force and --mirror are not used.
- After each promotion, the same branch and SHA are synced to GitLab in the same workflow run. Pushes made with GITHUB_TOKEN cannot be relied on to start another workflow.
- dev is also synced to GitLab after each push.
- GitLab is accessed with the GITLAB_TOKEN secret. It is given only the permissions that are needed (write_repository), and it is never printed, committed or written into a stored remote URL.
- The run is failed if the secret is missing, a push is rejected or the SHAs do not match afterwards.
- Concurrent promotion runs for the same branch are prevented.

The GITLAB_TOKEN secret is added by a human. If it is missing, this is recorded in CURRENT_ISSUES.md with the exact steps.
