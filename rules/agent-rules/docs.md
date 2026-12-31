# Documentation and production readiness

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

## 12. Production readiness

Every project is kept production ready. These files are created if missing and updated when affected:

- `README.md`, `CHANGELOG.md`, `PROGRESS.md`, `CURRENT_ISSUES.md`, `PLAN.md`, `docs/`.
- `docs/explanation.md`: the aim, stack and build of the project. `README.md` MUST link to it.
- `USAGE.md`: installation, configuration, commands, examples, troubleshooting.
- `SECURITY.md`: supported versions, vulnerability reporting and handling.
- `CONTRIBUTING.md`: setup, workflow, coding standards, testing, review.
- `CODE_OF_CONDUCT.md`: expected behavior, reporting, enforcement.
- `TERMS_AND_CONDITIONS.md`, `PRIVACY.md`: terms of use and data handling.
- `LICENSE`, third-party notices, `SUPPORT.md` (where to get help).
- `.env.example`, `.gitignore`, `.editorconfig`, issue and pull request templates, `CODEOWNERS`, CI/CD and dependency update configuration.
- For deployed or released projects, in `docs/`: deployment, rollback, backup, recovery, monitoring and architecture.

Any other file needed to run, maintain or release the project safely is also added. Inapplicable files are omitted, with the reason recorded in `PROGRESS.md`.

`docs/explanation.md` is written in plain language for a reader who is new to the project. It MUST cover:

- **Aim:** what the project does, the problem it solves and who it is for.
- **Stack:** each language, framework, service and main tool, its version and why it is used.
- **Build:** how the project is put together: structure, main parts, how data and control move between them, and how it is built, tested and deployed.

`README.md` MUST link to it as `[How this project works](docs/explanation.md)`.

Limits:

- Content must reflect what the repository actually does. Features, guarantees, contacts, response times and compliance claims are never invented.
- A license is not chosen or changed without human approval.
- Legal documents are marked as drafts until reviewed and approved by a human.
- Missing facts (contact, legal entity, jurisdiction) are marked `TODO` and recorded in `CURRENT_ISSUES.md`.
- A project is not called production ready while a required item is open.
