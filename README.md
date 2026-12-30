# devSkills

One set of Markdown rules and on-demand skills for CLI and GUI coding agents.
The POSIX installer runs in sh. Windows users can run install.cmd with the built-in Windows PowerShell. Agents load instructions
through their native configuration.

## Install

~~~bash
git clone https://github.com/bitzzdev/devSkills.git
cd devSkills
sh install.sh
~~~

Both installers write to your global agent configuration and skill directories.
Project files from earlier installs stay on disk.

- Repeat `--agent NAME` to select individual agents.
- Use `--no-personal` to disable Bitzzdev rule injection.
- Use `--dry-run` to preview changes.

On Windows, run `install.cmd` from Command Prompt. The same `--agent`,
`--dry-run` and `--no-personal` options apply.

Run `git pull --ff-only` in your checkout, then rerun the installer to update the managed instruction
blocks and skills. The installer preserves user-authored instruction text,
locally edited skills, and independent skill checkouts. An old copied skill
is retired only when it matches the known repository copy.

## Prompt hooks

The installer enables prompt hooks for Codex CLI, Claude Code, GitHub Copilot
CLI, and OpenCode. Each hook rereads the agent's installed global rules on
every prompt and places `FOLLOW THESE RULES` above them. Agents discover project
instructions through their usual mechanisms. The hook runs `gh auth status` and
`glab auth status` for GitHub.com and GitLab.com. It reports the active usernames
and adds the separate Bitzzdev rules when either is `bitzzdev`, `bitzzzdev`, or
`devlovescs`. The hook keeps raw authentication output out of the prompt.

On Linux and macOS, Codex, Claude Code, and Copilot hook installation requires
`jq`. Windows uses the built-in Windows PowerShell. OpenCode uses a native
plugin. Restart the agent after installation and review the new hook in Codex
`/hooks` to trust it when prompted. Use `--no-prompt-hooks` to skip hook
configuration on an install. For an installed hook, disable it in the agent
or remove the DevSkills entry from its hook configuration.

## Dev agent

To run Dev as the main agent in Codex, install with:

~~~sh
./install.sh --agent codex --main
~~~

On Windows, use `install.cmd --agent codex --main`. Restart Codex and launch
it normally. The installer adds a managed block to top-level
`developer_instructions` in Codex's `config.toml`. With `--main`, that block
contains both rule sets. Rerun with `--agent codex` alone to put only the shared
`AGENTS.md` rules in that block and restore the Dev subagent. User instructions
and other TOML settings are preserved. `--main` requires the personal rules.

The installer adds an opt-in **Dev** profile with both `AGENTS.md` and
`bitzzdev.md` in its instructions. It inherits the client's model and
permissions. The main agent keeps its global rules and prompt hooks.
Reinstall to refresh the profile from the latest checkout. The installer
preserves a user-owned profile at the same path. Use `--no-personal` to omit
or remove the installer-managed Dev profile.

| Client | Global profile | Use |
|---|---|---|
| Codex | `~/.codex/agents/dev.toml` | Restart and ask Codex to use the `Dev` subagent. |
| Claude Code | `~/.claude/agents/dev.md` | Launch `claude --agent dev` or ask Claude to use the `dev` subagent. |
| OpenCode | `~/.config/opencode/agents/dev.md` | Select `dev` as the active agent. |
| Kilo | `~/.config/kilo/agent/dev.md` | Select `dev` in the agent picker. |
| Gemini CLI | `~/.gemini/agents/dev.md` | Ask Gemini to delegate to the `dev` subagent. |
| Kiro | `~/.kiro/agents/dev.md` | Select `dev` in the agent picker. |
| GitHub Copilot CLI | `~/.copilot/agents/dev.agent.md` | Select **Dev** in `/agent`. |
| Cursor editor | `~/.cursor/agents/dev.md` | Ask Agent to use the `dev` subagent. |
| Antigravity | `~/.gemini/config/agents/dev.md` | Select `dev` or ask to invoke it as a subagent. |
| Pi | `~/.pi/agent/prompts/dev.md` | Use the `/dev` prompt template followed by the task. |
| Windsurf | `~/.codeium/windsurf/global_workflows/dev.md` | Run the `/dev` workflow in Cascade. |
| Aider | `~/.config/agent-skills/dev.md` | Launch `aider --read ~/.config/agent-skills/dev.md`. |

Client-supported configuration overrides apply. Local profiles rely on the
client's discovery and approval settings. They do not impose an execution
restriction on commands.

## Native locations

| Agent | Global rules | Global skills |
|---|---|---|
| Codex | ~/.codex/AGENTS.md or an existing AGENTS.override.md | ~/.agents/skills |
| Claude Code | ~/.claude/CLAUDE.md | ~/.claude/skills |
| OpenCode | ~/.config/opencode/AGENTS.md | ~/.config/opencode/skills |
| Kilo Code and CLI | ~/.config/kilo/AGENTS.md, referenced from Kilo configuration | ~/.agents/skills |
| Pi | ~/.pi/agent/AGENTS.md | ~/.pi/agent/skills |
| Gemini CLI | ~/.gemini/GEMINI.md | ~/.gemini/skills |
| Kiro | ~/.kiro/steering/devskills.md | ~/.kiro/skills |
| GitHub Copilot CLI | ~/.copilot/copilot-instructions.md | ~/.copilot/skills |
| Windsurf | ~/.codeium/windsurf/memories/global_rules.md | ~/.codeium/windsurf/skills |
| Antigravity | ~/.gemini/GEMINI.md | ~/.agents/skills |
| Aider | ~/.config/agent-skills/AGENTS.md, read through ~/.aider.conf.yml | ~/.agents/skills, referenced by the rules |
| Cursor | Copy ~/.config/agent-skills/cursor-user-rules.md into Cursor Settings > Rules > User Rules | ~/.cursor/skills |

The installer honors supported global configuration directory overrides.
For an Aider configuration in an unsupported YAML form, add the printed
rules path to the existing read setting.

These paths are for local agents. Codex Cloud instructions are managed
separately under Settings > Personalization > Custom instructions > Codex.

## Rules and skills

[Shared rules](rules/AGENTS.md) cover architecture, stack research, context-rich commits,
documentation updates, production readiness, and authenticated CI and deployment checks. [Bitzzdev rules](rules/bitzzdev.md) cover branch promotion for the
`bitzzdev` and `xehhq` organizations. The personal policy also requires full
headless testing in CI and reserves project dependency installs, builds, and
tests for CI runners.

[On-demand skills](skills) include [Minecraft Fabric](skills/minecraft-fabric-mod/SKILL.md),
[Google SEO](skills/seo/SKILL.md), [system design](skills/system-design/SKILL.md),
[performance optimization](skills/performance-optimization/SKILL.md), and [headless layout checks](skills/web-app-layout-check/SKILL.md).
The restored catalog draws from the 49 top-level skill documents in
`d4f25a8`, with independent-ideas guidance from `3034a0b` and critical-thinking
guidance from `a7ed820`.

Install from a repository checkout. GitHub CI validates the Markdown and tests
both native installers before changes are promoted to `pre-prod`.

If migrating from the old wrapper, launch your agent directly. On POSIX,
the optional --retire-legacy flag removes the installer-owned launcher.
With jq available, it also retires recognized watcher entries in local
settings. Remove separately created aliases from your shell configuration.
