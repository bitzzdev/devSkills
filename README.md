# Shared AI Agent Skills

A collection of reusable skills, references, and scripts for coding agents.

GitHub `bitzzdev/devSkills`, branch `dev`, is the source and publication destination.

## Default task behavior

Every task uses **independent-ideas** to consider useful improvements within
the requested scope. Substantive tasks also start with these skills:

- **agent-self-awareness** identifies the active model and harness. The model tier may increase research depth, but never lowers the correctness bar or the requested outcome.
- **skill-router** inventories all available skills and tags each one USE or SKIP with a reason. It reads the complete instructions for every relevant skill. It is the universal skill selector. **production-ready** is reserved for release readiness and production audits.

Other defaults are conditional:

- **human-writing** applies to all communication and project artifacts.
- **context-rich-commits** is used when starting work in an existing Git repository, committing, pushing, checkpointing, or handing off.
- **context-search** is used when resuming work or recovering prior agent decisions.
- **issue-research** and **debug-and-fix** are used for bugs, regressions, and unexpected behavior. **error-docs-lookup** is also used for build, toolchain, API, and runtime failures.
- **credential-safety** is used before commits, pushes, and releases.
- **deploy-checklist** is used before any deploy or promotion to a production branch. **testing-strategy** is used for tests and regression tests, **architecture** for decision records, **tech-debt** for refactoring priorities, **incident-response** for outages and postmortems, **standup** for progress summaries, and **skill-creator** when creating or changing a skill.

Model reasoning and provider settings are not modified by the skills.

## Skill inventory

| Skill | Purpose |
|---|---|
| agent-self-awareness | Detects the active model and harness, then sets an evidence-based research protocol. |
| skill-router | Inventories all skills and tags each USE or SKIP for every task. |
| independent-ideas | Uses examples to generate and verify task-specific improvements within the requested scope. |
| issue-research | Searches project and upstream issue trackers, pull requests, discussions, and maintainer fixes. |
| andrej-karpathy-guidelines | Applies simplicity and surgical changes with an explicit behavior-preservation rule. |
| android-app-dev | Native Android development with Kotlin/Java, Compose, Gradle, and CI guidance. |
| base-package-tracker | Tracks upstream package releases and downstream integration impact. |
| bento-terminal-orchestration | Coordinates interactive agents in SSH terminals using tmux, Zellij, or Screen. |
| context-rich-commits | Preserves project context in commits, checkpoints, CI monitoring, and handoffs. |
| context-search | Recovers prior agent work and verifies it against the live repository. |
| credential-safety | Prevents credentials from entering commits and remote repositories. |
| debug-and-fix | Reproduces defects, finds root causes, fixes behavior, and verifies regression tests. |
| deep-research | Reconstructs feature behavior and integration context when porting or adapting code. |
| error-docs-lookup | Reads current official online documentation before fixing toolchain, syntax, API, and build failures. |
| stack-rules | Researches current dependency versions, deprecated packages, alternatives, syntax, formats, and upstream changes. |
| ci-watch | Monitors GitHub Actions for the exact development commit after every push. |
| cli-cicd-test | Tests launch behavior, public functions, commands, flags, and combinations in GitHub Actions. |
| ci-cd-build-only | Efficient CI/CD build validation and artifact generation without comprehensive testing. |
| ci-cd-maximum-testing | Comprehensive automated CI/CD testing, debugging, optimization, and integration validation. |
| google-seo-skill | Applies Google's official SEO guidance to public websites intended to rank. |
| human-writing | Keeps communication and project writing factual and natural. |
| iris-shaderpack-dev | Develops and debugs Iris and OptiFine-compatible Minecraft shaderpacks. |
| minecraft-fabric-mod | Develops Minecraft Java mods using Fabric and Loom. |
| parallel-agent-orchestration | Splits independent work across subagents and background processes safely. |
| persistent-goal-execution | Preserves the complete objective through retries, waits, and context changes. |
| ponytail | Keeps implementation simple without dropping required behavior or verification. |
| ponytail-audit | Audits a repository for bugs, security, scaling, tests, performance, and verified dead code. |
| ponytail-debt | Tracks deliberate shortcuts and their revisit conditions. |
| ponytail-gain | Displays published Ponytail benchmark results without inventing project savings. |
| ponytail-help | Explains Ponytail levels and companion skills. |
| production-ready | Coordinates release readiness, documentation, legal review, audits, and CI. |
| code-review | Reviews changes for security, performance, correctness, and accidentally deleted behavior. |
| documentation | Writes READMEs, API docs, runbooks, architecture docs, and onboarding guides. |
| system-design | Designs systems, APIs, data models, and service boundaries with explicit trade-offs. |
| architecture | Creates and evaluates architecture decision records with explicit options and consequences. |
| deploy-checklist | Verifies release readiness for the exact commit, with rollback triggers decided in advance. |
| incident-response | Runs triage, status updates, mitigation, and a blameless postmortem. |
| skill-creator | Creates, tests, improves, and packages skills, and tunes skill descriptions. |
| standup | Builds a standup update from real activity without inventing work. |
| tech-debt | Finds, scores, and plans the repayment of technical debt without deleting live behavior. |
| testing-strategy | Designs test plans and regression tests and reports the real results. |
| skill-recall | Keeps the selected skills in force mid session with a state file, checkpoints, and an optional background timer or watcher. |
| systematic-issue-sweep | Finds related instances of a defect pattern and adds recurrence guards. |
| threejs-awwwards-site | Builds Three.js and WebGL sites with scroll choreography and performance fallbacks. |
| website-layout-replicator | Recreates a reference layout using the project's own content and assets. |
| workspace-rules | Guides an agent to create, read, and commit a workspace-specific rules file named RULES.md at the repository root. |
| modrinth-rules | Guides an agent to check a Minecraft mod project against Modrinth's Content Rules and Terms of Use before publishing, with a focus on generative AI usage. |
| cli-cicd-test | Guides an agent to test a CLI or software project on CI/CD: ensure the software launches, run every exported or public function, and exercise function combinations. |

The original upstream Karpathy and Ponytail source files are retained with their attribution and license details. Local adaptations are documented separately from the upstream snapshots.

## Install

Clone the development branch and run the installer:

    git clone --branch dev https://github.com/bitzzdev/devSkills.git
    cd skills
    ./install.sh

Include personal skills (such as bitzzdev) with:

    ./install.sh --personal

The installer copies every standard skill into the supported agent skill
directories. Personal skills are excluded unless `--personal` is given:

    ./install.sh            # standard skills only
    ./install.sh --personal # standard skills plus personal skills
    ./install.sh --everything /path/to/project   # skills + personal + rules + shell + timers

On each run, it removes the existing installed copy of each repository skill
and copies the current version again. This refreshes installed skills after a
`git pull`. Unrelated skills are left untouched. Local edits inside managed
skill folders are overwritten. Use `./install.sh --dry-run` to preview the
replacements and copies.

| Agents | User skill directory |
|---|---|
| OpenCode, Codex, Cursor, Gemini CLI, GitHub Copilot CLI | ~/.agents/skills/ |
| Claude Code | ~/.claude/skills/ |
| Kiro | ~/.kiro/skills/ |

## Install from any workspace with `devsk`

Seed the executable from the GitHub checkout once, then run it in a project:

```bash
git clone --branch dev https://github.com/bitzzdev/devSkills.git
cd devSkills
./devsk seed
cd /path/to/project
devsk init
```

For a Git checkout, `devsk seed` creates one local checkout in
`~/.local/share/devsk/skills` with the same `origin` and installs the launcher
in `~/.local/bin`. Add the launcher directory to `PATH` if needed. Use
`devsk --repo /path/to/checkout init` to use an existing checkout directly.

`devsk init` fetches once from the selected checkout's own `origin`.
It fast-forwards the current branch when possible, then copies skills from
that checkout to the client directories. A checkout with local edits keeps
those edits and supplies its current files. Existing skill clones that share the same origin and branch fast-forward
from the local checkout. Independent, dirty, and divergent clones keep
their local files. `devsk fetch` updates just the selected checkout.
`devsk update` also refreshes skill copies and registered workspace rules.
`--dry-run` previews those steps without fetching.

For a seed created by an older version as a plain copy, rerun `./devsk seed`
from the current Git checkout to point the launcher at it.

If you see per-folder output such as `source: origin/dev at ...`, refresh
the launcher and shell helpers from the current checkout:

```bash
./devsk --repo "$PWD" update
```

Start a new shell before using the refreshed `skill -p` or `skill-pull`
helper.

`devsk init` registers the workspace, installs every skill including
`bitzzdev`, and adds project instructions, shell helpers, the skill-recall
timer, and Codex and Claude Code prompt hooks. The native instructions are
available to Codex, OpenCode, Antigravity CLI, Kilo Code, Claude Code, Pi,
and clients that discover `AGENTS.md`. A new Aider workspace gets a
`.aider.conf.yml` that reads `AGENTS.md`. When a project already has an
Aider config, keep it and pass `aider --read AGENTS.md` or add the file to
its existing read list.

## Skill reminders

The Codex and Claude Code prompt hooks start a background timer for the
current session. A due reminder is added on the next prompt. During long
tool runs, the workspace rules tell the agent to check for it at phase
changes and other skill-recall checkpoints. Start a new session after
installation and review the Codex hook with `/hooks` when prompted.

Other clients start and check the same timer through the workspace rules:

```bash
devsk timer start my-session
devsk timer check my-session
devsk timer stop my-session
```

The timer flags a reminder every five minutes and exits after twelve hours
without a checkpoint or prompt. The agent rereads the saved routing
decision when it receives a reminder or reaches a skill-recall checkpoint.

Edit the common rules in `agent-instructions/AGENTS.md`, then run
`python3 scripts/sync_agent_rules.py` before committing. The installer
refreshes the updated rules in each registered workspace.

## Install project instructions

Register a project workspace once:

    ./install.sh --workspace /path/to/project

Omit the path to register the current working directory:

    ./install.sh --workspace

The installer writes a persistent registry to
`${XDG_CONFIG_HOME:-$HOME/.config}/agent-skills/workspaces.json`.
The registry stores canonical workspace paths, not project contents or credentials.
On every later run of `./install.sh`, the installer refreshes the managed
instruction sections in every registered workspace before refreshing the
user-level skill copies. This also happens after pulling newer skills from
GitHub. Registering another workspace refreshes all registered workspaces.

Install or refresh workspace instructions and user-level skills in one command:

    ./install.sh --all /path/to/project

Preview changes without registering new paths or writing files:

    ./install.sh --workspace /path/to/project --dry-run
    ./install.sh --dry-run

List or unregister saved workspaces:

    ./install.sh --list-workspaces
    ./install.sh --forget-workspace /path/to/project

Unregistering a workspace does not delete its instruction files. Missing
registered directories are skipped and retained in the registry so a
temporarily disconnected or mounted workspace is not silently forgotten.
The registry is user-local and should not be committed to project repositories.

### Workspace instruction files

The installer copies dedicated root supplements into each project:

- `AGENTS.md`: shared bootstrap for Codex, OpenCode, Kiro, and compatible agents.
- `OPENCODE.md`, `CODEX.md`, `COPILOT.md`, `CURSOR.md`, and `KIRO.md`: agent-specific supplements.
- `CLAUDE.md` and `GEMINI.md`: native project context files.

It also installs each agent's native instruction entry point:

| Agent | Native workspace instruction |
|---|---|
| OpenCode | `AGENTS.md` |
| Codex | `AGENTS.md` |
| Claude Code | `CLAUDE.md`, with `@AGENTS.md` import |
| Gemini CLI | `GEMINI.md` |
| GitHub Copilot | `.github/copilot-instructions.md` and `AGENTS.md` |
| Cursor | `.cursor/rules/shared-skills.mdc` and `AGENTS.md` |
| Kiro | `.kiro/steering/shared-skills.md` and `AGENTS.md` |

The native entry points contain the shared rules in full. The optional root
supplements carry the same rules and additional client-specific notes.

Missing files are created. Existing files are preserved and receive a managed
section. Later runs replace only the section between the shared-skills markers,
leaving project-specific text outside it untouched. Required Cursor and Kiro
frontmatter is merged without deleting unrelated keys. Symlink destinations
and a symlinked registry are rejected.

The workspace files instruct agents to synchronize the shared skills,
inventory all skills, select USE or SKIP with reasons, and read every selected
`SKILL.md` plus mandatory references in full. They cannot guarantee compliance
if an agent ignores project instructions. Confirm discovery in the active
agent's loaded-instructions view.

## Repository workflow

- Work on dev or a feature branch.
- Read the current checkpoint and Git history before editing.
- Use skill-router for USE/SKIP selection. Do not use production-ready as a universal router.
- For defects, research issue trackers and maintainer fixes before implementing a behavior-preserving repair.
- Keep the complete feature and its registration points. Never delete a failing component merely to make a build pass.
- Routine commits and pushes to dev are pre-authorized. Push completed work without asking, then monitor GitHub Actions for the exact pushed SHA.
- On every CI failure, read error-docs-lookup, search the web for the specific error, open official versioned documentation, fix the root cause, push the repair, and repeat the CI watch.
- Run project checks in GitHub Actions, not locally.
- Walk deploy-checklist, then promote to the production branch only after required CI passes and the user has explicitly authorized that target.
## Personal skills

The bitzzdev skill records the maintainer's personal Git identities,
authentication preferences, repository conventions, and development workflow.
It is a personal skill: it is never installed by default and is excluded from
the standard skill distribution. Install it explicitly:

    ./install.sh --personal

This installs every standard skill plus bitzzdev. Personal skills are never
installed implicitly, and the --personal flag controls installation only; it
never changes repository visibility. No credentials, tokens, or SSH private
keys are stored in personal skill files. The router loads `bitzzdev` for
repository work once installed. It verifies member access and organization ownership under `bitzzdev` on GitHub and GitLab. It applies any project-specific destination limits, including GitHub-only publication for devSkills.

## Validation

The GitHub Actions workflow runs skill validation, Python compilation, writing scanner tests, changed-file checks, shell syntax checks, installer tests, and sync tests on Python 3.12 and 3.15. It uses the current checkout and setup-python actions with a pinned PyYAML dependency.


## License

See LICENSE.


## Mandatory project workflow

Before code changes, use `stack-rules` to research current stack versions,
deprecated dependencies and replacements, new syntax and formats, and
upstream changes. When an error occurs, use `error-docs-lookup` and read the
actual official online documentation.

All builds, installs, tests, type checks, lint checks, and runtime checks run
in GitHub Actions on dev, never locally. Use `ci-watch` after every push and
`cli-cicd-test` for software behavior tests. GitLab is a synchronized
repository mirror, not CI validation evidence.
