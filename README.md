# Shared AI Agent Skills

A collection of reusable skills, references, and scripts for coding agents.

GitHub `bitzzdev/devSkills`, branch `dev`, is the source and publication destination.

## Run an agent under DevSK

The source checkout launcher builds the Rust supervisor with Cargo. The Linux release installer supplies the prebuilt supervisor. The supervised
CLI keeps its normal terminal, arguments, and exit status:

```sh
devsk codex
devsk codex exec --model your-codex-model "Review this project"
devsk --skills ./team-skills claude
devsk --skill-repo https://github.com/your-team/agent-skills.git codex
devsk --provider openrouter --model openrouter/auto codex
```

Put wrapper flags before the agent name and agent flags after it. Use
`devsk run /path/to/agent` for other executables. `devsk container start`,
`status`, and `stop` manage the live wrapper. The native supervisor is a
process wrapper for Linux and macOS.

DevSK defaults to the GitHub devSkills repository and fast-forwards a clean
cached checkout before launch. `--skills` accepts an absolute path, a path
relative to the working directory, or a Git URL. The config screen
(`devsk --config`) saves a user-level skills source. `DEVSK_SKILL_DIR` and
`DEVSK_REPO` can also select it. `--no-clone` uses the current cache or a
local folder. Only skill data and rules are read from custom sources.

Codex and Claude Code supply transcript paths and tool events through their
native hooks. Accept the newly installed hooks in Codex with `/hooks` when
prompted. The watcher sends corrections at supported hook boundaries and can
request a single follow-up on a stop. The configured watcher model gets the first review using bounded activity
summaries. Local checks take over when the provider is unavailable or the
model gives no usable recommendation. `--share-transcript` or
the corresponding config choice includes best-effort redacted conversation
excerpts. `--no-monitor` leaves the selected skills context available and
disables observation. Other CLIs retain argument passthrough and can send
events through a native adapter that invokes the DevSK hook entry point.
They need such an adapter for automatic transcript feedback.

Interactive sessions show the main agent on the left and DevSK watcher
activity on the right. In narrower terminals, the watcher appears below the
agent. Its activity log shows which hooks connected, when DevSK requested a
model review, whether a response arrived, and when local checks took over.

The watcher starts immediately by default. In `devsk --config`, choose **Set
watcher startup** to wait for the first submitted prompt. A `UserPromptSubmit`
hook starts the watcher directly. If that hook is missing, the pane shows that
input was sent and waits for a tool or turn-end hook to confirm the turn. If
Codex hooks never connect, use `/hooks` to review and trust the DevSK hooks.
Press **F7** to start or resume the watcher and **F8** to pause it. **Toggle
top-left controls** hides the shortcut menu. These settings apply to new sessions.

`devsk provider`, `devsk mcp`, and workspace commands remain available.
The Rust supervisor does not require the legacy MCP watcher.

## Default task behavior

Every substantive task uses **criticalThinking** as an always-on default: the user's premise is questioned, alternatives are considered, and self-critique is performed before coding. No other skill is always-on by name; skills are loaded strictly on demand when their trigger matches.

## Skill inventory

Skills are stored as JSON objects in `skills/<name>.json` with a human-readable `SKILL.md` router document in `skills/<name>/SKILL.md`. The JSON contains `name`, `description`, `trigger`, `personal`, `content`, `do`, and `dont` fields. The SKILL.md contains frontmatter plus full instructions.

| Skill | Trigger |
|---|---|
| simplicity | coding, reviewing, or refactoring code |
| androidDev | native Android app development |
| architecture | designing a new system, service, API, or component |
| bitzzdev | managed bitzzdev repository work (personal, MUST USE when user is bitzzdev) |
| credentialSafety | before commits, pushes, releases |
| criticalThinking | question user premise; verify before coding (always-on default) |
| deepResearch | reconstruct feature from repo before porting |
| deployChecklist | before deploy, release, or production promotion |
| docs | write docs for a feature, API, or project |
| errorDocs | every build/compile/syntax/lint/install/test/CI failure |
| seo | public website for search ranking |
| writing | every substantive task and all project-facing text |
| incidentResponse | outage, urgent alert, status update, postmortem |
| independentIdeas | every task |
| irisShader | Minecraft Iris/OptiFine shaderpacks |
| goalExecution | long tasks across retries, waits, context changes |
| ponytail | every coding task |
| productionReady | user asks for release readiness or audit |
| skillCreator | create, edit, test, or package a skill |
| standup | daily standup or progress summary |
| techDebt | code health reviews, refactoring priorities |
| threejs | Three.js/WebGL award-style sites |
| webAppLayoutCheck | web app or UI layout implemented or changed |
| workspaceRules | every substantive task |

## Baseline rules

The following rules are always on and enforced by `devsk verify` plus git hooks:

- IF code/config changes -> code-review your own diff before committing.
- IF command fails -> errorDocs, search exact error, open versioned docs, fix root cause.
- IF writing text -> writing: passive, impersonal, no emoji, no em/en dashes.
- IF user statement is a rule (should/must/always/never) -> save to cstate/rules.json before committing.
- IF starting in git repo -> read latest checkpoint, history, branch, worktree first.
- IF pushing -> verify gh/glab write access; if user is bitzzdev, identity bitzzdev <bitzzdev@gmail.com> and push dev via gh (GitHub) and glab (GitLab); otherwise push as the authenticated developer.
- IF dev CI green -> promote dev -> pre-prod on all remotes, sync all branches (dev, pre-prod, prod, main).
- IF dev CI red -> fix until green, re-push to dev, re-watch CI; loop until green.
- IF pre-prod -> prod -> explicit human verification only, never automatic.
- CI: run fast local checks (devsk verify, scan.py, unit tests) before committing; GitHub Actions on dev is authoritative.

## Workspace state

Workspace-specific tracking is maintained in `cstate/`:

- `cstate/progress.json` - current phase, checkpoints, active skills, last commit, CI status
- `cstate/issues.json` - open and resolved issues
- `cstate/rules.json` - workspace-specific rules

## Install a prebuilt Linux release

The release installer uses public HTTPS asset URLs. Install with either
curl or wget:

```sh
curl -fsSL https://github.com/bitzzdev/devSkills/releases/latest/download/installDevsk.sh | bash
# Or
wget -qO- https://github.com/bitzzdev/devSkills/releases/latest/download/installDevsk.sh | bash
```

It selects Linux x86-64 or ARM64, verifies the SHA-256 checksum, and
installs `devsk` under `~/.local/bin` by default. The archives target
glibc 2.35 or newer. Cargo is optional for release installs. Use
`bash installDevsk.sh v0.1.0` with a downloaded script to pin a release.
Rerun the installer to update. The installer retries downloads and uses
direct release URLs without a GitHub account or REST API quota. GitHub
may still throttle its download service.

Tags matching the version in `Cargo.toml`, such as `v0.1.0`, trigger
the release workflow. It builds and tests both architectures, verifies
both assets, and publishes them with the installer.

## Install

Clone the development branch and initialize the workspace:

    git clone --branch dev https://github.com/bitzzdev/devSkills.git
    cd devSkills
    ./devsk init

Initialization registers the workspace, installs rule files and skills,
configures native Codex and Claude Code hooks, and installs the launcher
and shell helpers. The native watcher runs when an agent launches through
DevSK. The separate legacy installer retains the optional MCP setup.

### MCP installation

The MCP server watcher is installed per agent with `devsk mcp`:

    devsk mcp same-model always-on codex
    devsk mcp custom always-on claude --provider anthropic --model claude-3-5-sonnet

Supported harnesses: codex, claude, opencode, aider, kilo, pi, all.

The MCP server runs at `mcp-server/server.py` over stdio and exposes tools: `devsk_status`, `devsk_skill_followup`, `devsk_set_config`, `devsk_get_config`, `devsk_detect_difficulty`.

### devsk commands

- `devsk init [PATH]` - install skills, workspace rules, and native hooks
- `devsk mcp <variant> <mode> <harness>` - install MCP watcher for an agent
- `devsk mcp status` - show watcher status and configuration
- `devsk mcp skill-followup` - show current skill follow-up recommendation
- `devsk skills` - list all skills with triggers
- `devsk skill <name>` - read a specific skill's JSON content
- `devsk skill suggest <description>` - get skill recommendations for your task.
- `devsk verify` - run the deterministic pre-commit gate
- `devsk block-push` - block force pushes, direct prod pushes, and secrets

The original upstream Karpathy and Ponytail source files are retained with their attribution and license details. Local adaptations are documented separately from the upstream snapshots.
