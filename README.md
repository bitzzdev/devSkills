# Shared AI Agent Skills

A collection of reusable skills, references, and scripts for coding agents.

GitHub `bitzzdev/devSkills`, branch `dev`, is the source and publication destination.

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

## Install

Clone the development branch and run the installer:

    git clone --branch dev https://github.com/bitzzdev/devSkills.git
    cd devSkills
    ./install.sh --everything

The installer:

1. Registers the workspace in the XDG config registry
2. Copies AGENTS.md to the workspace
3. Installs tool hooks (Codex hooks.json, Claude Code settings.json)
4. Installs the `devsk` binary to `~/.local/bin/devsk`
5. Installs shell helpers for bash, zsh, and fish
6. Installs the MCP server watcher and per-agent MCP client configs
7. Force-clones (replaces) all skill JSON and SKILL.md files into agent skill directories

Include personal skills (such as bitzzdev) with:

    ./install.sh --everything --personal

### MCP installation

The MCP server watcher is installed per agent with `devsk mcp`:

    devsk mcp same-model always-on codex
    devsk mcp custom always-on claude --provider anthropic --model claude-3-5-sonnet

Supported harnesses: codex, claude, opencode, aider, kilo, pi, all.

The MCP server runs at `mcp-server/server.py` over stdio and exposes tools: `devsk_status`, `devsk_skill_followup`, `devsk_set_config`, `devsk_get_config`, `devsk_detect_difficulty`.

### devsk commands

- `devsk init [PATH]` - install all skills, rules, hooks, and MCP into a workspace
- `devsk mcp <variant> <mode> <harness>` - install MCP watcher for an agent
- `devsk mcp status` - show watcher status and configuration
- `devsk mcp skill-followup` - show current skill follow-up recommendation
- `devsk skills` - list all skills with triggers
- `devsk skill <name>` - read a specific skill's JSON content
- `devsk skill suggest <description>` - get skill recommendations for your task.
- `devsk verify` - run the deterministic pre-commit gate
- `devsk block-push` - block force pushes, direct prod pushes, and secrets

The original upstream Karpathy and Ponytail source files are retained with their attribution and license details. Local adaptations are documented separately from the upstream snapshots.
