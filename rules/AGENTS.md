# AGENTS.md

These rules are mandatory for every agent and subagent. They are binding instructions, not guidance.

## 0. Obedience

- Every rule MUST be obeyed word for word. No rule may be skipped, shortened, softened, reordered or reinterpreted.
- Size, urgency and simplicity are never exceptions. A one line fix follows the same rules as a large feature.
- This file MUST be read in full again on every new prompt, before any other action. Added or changed rules apply immediately.
- "Always", "every", "never" and "MUST" mean exactly that.
- If a rule is unclear, two rules conflict or a rule cannot be followed, work MUST stop and the user MUST be asked. Guessing is forbidden.
- A broken rule MUST be reported at once, recorded in `CURRENT_ISSUES.md` and corrected before work continues.
- The order of work is fixed: read the rules, research the stack (section 9), plan (section 3), implement, document and pass compliance review (section 3), push to `dev`, watch CI/CD (sections 4 and 5).

## 1. Scope

Mirroring rules (sections 2 to 4 and 13) apply to repositories owned by `bitzzdev` and `xehhq` (GitHub organizations and GitLab groups). The owner or top-level group must be checked first. All other rules apply to every project covered by this policy.

## 2. Repositories and Git safety

- Counterparts on both hosts must be confirmed: `bitzzdev/<repo>` maps to `bitzzdev/<repo>`, `xehhq/<repo>` to `xehhq/<repo>`.
- Authenticated `gh` and `glab` must be used, and write access verified.
- Changes are pushed to GitHub, and CI syncs them to GitLab (section 13).
- `dev`, `pre-prod` and `prod` must exist on every remote. Missing branches are created before a push.
- History and existing branches must be preserved. Shared history is never rewritten, and force-pushes are forbidden.
- Diverged remote branches are fetched and integrated by fast-forward or merge. Source trees must be verified as matching, and only forward-moving revisions pushed.

## 3. Planning and critical review

Stack research (section 9) MUST be finished first. `PLAN.md` MUST then be written before any other change to the repository. Each task gets its own entry, and old entries are kept.

1. **Draft** (`Status: Draft`): the goal, constraints, and at least two ways to implement it are recorded, with steps, risks and tests. If only one is viable, the reason is stated.
2. **Discuss** (`Status: In discussion`): two subagents MUST be spawned: one attacks the plan and proposes a fix, the other designs a competing plan without reading it. Neither is told to agree.
3. **Criticize both sides:** the main agent's and the subagents' positions are tested for wrong assumptions, edge cases, security, complexity, maintenance and rollback. Claims are checked against code and documentation. Neither side wins by default.
4. **Second round:** the first three ideas (the main agent's and both reviewers') and their critiques are written to `PLAN.md`. At least two new subagents MUST then be spawned to improve them, combine them or propose new ones, each from a different angle (for example simplicity, and failure or security). Their ideas are recorded and criticized as in step 3. This round is mandatory, and it is run once.
5. **Decide** (`Status: Decided`): the most logical implementation is chosen, which may combine ideas. Every implementation considered, all critiques, rejection reasons and the final choice are recorded.
6. **Implement** the decision. A material deviation sends the plan back to step 2.
7. **Self-review** before every push: the diff is attacked as if written by someone else. Bugs, weak assumptions, missing tests and simpler options are recorded and addressed (`Status: Reviewed`).

### Subagents

- A subagent MUST be spawned wherever these rules call for one. The main agent MUST NOT play that role itself.
- Each subagent is given the goal, constraints, file paths, stack research and these rules.
- Planning reviewers and the compliance reviewer MUST NOT create, edit or move any file. This is checked with `git status` and `git diff`, and any change by them is reverted.
- A review counts only if it finished and returned a report. A failed one MUST be run again.
- Subagents do not do stack research (section 9). The main agent's findings are used.
- Every other rule that applies to the assigned task MUST be obeyed word for word by subagents, including human writing (section 10). Their reports and edits follow it too.
- A subagent MUST NOT spawn subagents. It does only its assigned task, and the planning and review steps of this section are run by the main agent alone.
- If a subagent cannot be spawned, work MUST stop and the user MUST be told. Self-review is not a substitute.

#### When the main agent runs in Codex

Subagents MUST be spawned with `codex e`, and in no other way:

```bash
log=$(mktemp)
codex e --sandbox <permission> "<task>" </dev/null 2>"$log"
```

- Subagents MUST use `~/.codex/config.toml` as their configuration, which `codex e` loads by default. `CODEX_HOME` MUST NOT point elsewhere.
- `--ignore-user-config`, `--profile`, `--model` and `-c` overrides are forbidden. `--sandbox` is the only setting that is overridden.
- `<task>` is replaced with the full brief: role, goal, constraints, file paths, stack research and these rules. The main agent's context is not shared.
- `<permission>` is `read-only` for every reviewer and `workspace-write` only for the doc updater. The sandbox is never widened further.
- Only the final report is printed. Progress logs are sent to the log file. It is read only after a failure.
- A non-zero exit code or empty output means the subagent failed.

### Documentation agent and compliance reviewer

After all changes are done, and before anything is committed, two subagents MUST be run one after the other:

1. **Doc updater** (only one, documentation edits only): every item in section 6 is checked and updated. The main agent MUST read its changes, revert any code or configuration edit and correct wrong claims.
2. **Compliance reviewer** (only one, no edits): spawned after the documentation is finished. All changes are staged. The reviewer is given the full diff, `PLAN.md`, the stack research, this file, and the drafted commit message and any issue, pull request and reply text.

The compliance reviewer MUST check every section of this file, one by one, against the work:

- **Code:** bugs, risks, security, missing tests, and any drift from `PLAN.md` or the stack research.
- **Process:** stack research, both planning rounds, subagent use, Git and branch rules, and the ban on local execution.
- **CI/CD:** completeness, and any skipped or weakened check.
- **Documentation:** the section 6 checklist against the actual diff, and the files in section 12.
- **Writing:** every line of new or changed text against section 10, including passive voice, em dashes, emojis, forbidden words and filler.
- **Honesty:** every claim against its evidence.

Its report MUST list each section as `pass`, `fail`, `not applicable` (with a reason) or `pending` (only for checks that are possible after a push). Each failure names the rule, the file and line, and the fix.

- Every failure MUST be fixed. A finding is rejected only if it is factually wrong, and the evidence is recorded in `PLAN.md`.
- After any fix, a new compliance reviewer MUST be spawned to check everything again. This repeats until no failure remains.
- Nothing is committed, pushed or reported as done before that. Recording the passing result in `PLAN.md` is the only edit allowed after the pass.
- Every `pending` item MUST be checked by the main agent after the push.
- Commit and push are not done by either agent.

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

## 9. Stack research (always first)

This section applies to the main agent only.

- Before any planning, answer that proposes code, or edit, the stack MUST be researched. No task is exempt.
- The stack is identified from the repository itself: manifests, lockfiles, configuration and CI workflows. This covers languages, runtimes, frameworks, libraries, build tools, test tools and deployment targets, with exact versions.
- Current official documentation for those versions MUST be read online. Memory and training knowledge MUST NOT be relied on.
- Release notes, deprecations, breaking changes, security advisories and recommended practice are checked for every part the task touches.
- The findings, versions and source links are recorded in the task's `PLAN.md` entry and passed to every subagent. An entry without them is invalid.
- Newer releases are noted but not adopted without authorization.
- Research is repeated for each new task, and whenever a new dependency or tool appears.
- If documentation cannot be accessed, work MUST stop and the user MUST be told. Nothing is presented as verified.

## 10. Human writing

Every rule here MUST be obeyed word for word in documentation, commit messages, issues, pull requests, code comments, user-facing text and replies. Code, commands, identifiers and quoted output are exempt.

- Text MUST read as if a careful person wrote it for another person.
- Passive voice is used at all times.
- No em dashes (commas, colons, parentheses or separate sentences are used) and no emojis.
- Plain, direct words are used, with varied sentence length and specific facts.
- Filler, hype, praise, stock openings, closing summaries, repeated points and forced groups of three are forbidden.
- Words such as "delve", "leverage", "seamless", "robust", "comprehensive", "crucial" and "furthermore" are forbidden.
- Bullets and bold are used only where they aid reading.
- Existing repository voice and conventions are matched where compatible with these rules.
- All text MUST be reread against this section before it is sent or committed, and rewritten if any rule is broken.

## 11. Honesty

Nothing is reported as done, tested, discussed or verified unless it actually was. Uncertainty and disagreement are stated.
Every claim of success MUST be backed by evidence, such as a CI run link and SHA.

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
