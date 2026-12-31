# CI/CD, promotion and sync

## 4. Promotion

1. Authorized changes go to `dev` first.
2. Source trees are verified as matching across remotes.
3. Dev CI MUST be watched for every pushed revision until green for the exact SHA. Promotion does not start earlier.
4. Red CI is fixed on `dev` and watched again. A red, pending, skipped, cancelled or missing run counts as not green, and such a revision is never promoted.
5. The green source is promoted to `pre-prod` on all remotes through the manual workflow (section 13). No human confirmation is needed.
6. Promotion stops at `pre-prod`.

Nothing is pushed to `prod` without explicit human verification and approval of the exact `pre-prod` revision. Approval never carries over to another revision.

## 5. Testing and CI/CD

### No local execution

- Nothing from the project is run on a local machine, agent sandbox or subagent environment. This is forbidden without exception.
- The ban covers dependency installs, builds, compiles, tests, linters, type checks, formatters, code generators, dev servers, project scripts, containers and dry runs.
- "Just to check", "faster locally" and "only one test" are not valid reasons.
- Locally, only reading, editing, Git operations, `gh` or `glab` calls and the spawning of subagents (section 3) are allowed.
- A check that is needed but not in CI/CD MUST be added to CI/CD and run there.

### Full CI/CD

- Every project MUST have complete CI/CD. If it is missing or incomplete, it is built before any other work is delivered.
- Every push runs the full headless suite on all supported targets: locked dependency install, dependency and security checks, format check, lint, type checks, builds, and unit, integration, regression and end-to-end tests. A stage that does not apply is recorded in `PLAN.md` with the reason.
- Real entry points, invalid input, recovery, upgrades and built artifacts MUST be covered, with isolated fixtures, headless browsers and emulators as needed.
- Releases and deployments happen only through CI/CD. Manual builds, uploads and deployments are forbidden.
- Every change in behavior MUST come with tests in the same commit. Every bug fix MUST come with a regression test.
- Checks MUST NOT be skipped, disabled, weakened or ignored to get a green run. `[skip ci]`, `continue-on-error` on required checks, deleted tests and lowered thresholds are forbidden.
- The run for the exact pushed SHA MUST be watched until it finishes. Work is not reported as done before it is green.
- After a failure, the logs MUST be read and the documentation researched before a fix is made. The fix goes to `dev`, and the new revision is verified. Blind retries are forbidden.

## 13. Promotion and GitLab sync workflows

Every repository in scope (section 1) must have GitHub Actions workflows for promotion to `pre-prod` and `prod` and for GitLab sync, created if missing.

- Promotion starts only by `workflow_dispatch`, never by push, merge or schedule, and requires the exact commit SHA as input.
- `pre-prod` promotion is refused unless the SHA is on `dev` with green CI. An agent may trigger it.
- `prod` promotion is refused unless the SHA is the one on `pre-prod` with green CI. It is triggered by a human, or by an agent only after approval (section 4).
- A `prod` environment with required reviewers is used where the GitHub plan supports it.
- Branches move only by fast-forward or merge. `--force` and `--mirror` are not used.
- GitLab sync MUST be done by CI, branch for branch, with the same SHA:

  | GitHub event | GitLab branch updated |
  | --- | --- |
  | Push to `dev` | `dev` |
  | Promotion to `pre-prod` | `pre-prod` |
  | Push to `prod` | `prod` |

- The sync for a promotion runs inside the promotion run itself, because pushes made with `GITHUB_TOKEN` MUST NOT be relied on to start another workflow.
- A `prod` push made outside the promotion workflow still starts the sync, through a `push` trigger on `prod`.
- Agents and humans MUST NOT push to GitLab `dev`, `pre-prod` or `prod` by hand.
- A promotion or push is not done until GitLab shows the same SHA as GitHub.
- GitLab access uses the `LAB_TOKEN` secret with only the needed permission (`write_repository`). It is never printed, committed or written into a stored remote URL.
- The run fails if the secret is missing, a push is rejected or SHAs do not match afterwards.
- Concurrent promotion runs for the same branch are prevented.
- `LAB_TOKEN` is added by a human. If missing, this is recorded in `CURRENT_ISSUES.md` with the exact steps.
