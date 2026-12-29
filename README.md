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

- Use `--workspace /path/to/project` to install rules in that workspace too.
- Repeat `--agent NAME` to select individual agents.
- The Bitzzdev rules apply within its organization. Use --no-personal to omit them.
- Use `--dry-run` to preview changes or `--global-only` to skip registered workspaces.
- Use `--list-workspaces` to list registered workspaces and `--forget-workspace PATH` to stop refreshing one.

On Windows, run `install.cmd` from Command Prompt. The same `--agent`,
`--workspace`, `--dry-run`, and `--no-personal` options apply.

Run `git pull --ff-only` in your checkout, then rerun the installer to update the managed instruction
blocks and skills. The installer preserves user-authored instruction text,
locally edited skills, and independent skill checkouts. An old copied skill
is retired only when it matches the known repository copy.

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

The installer honors supported configuration-directory overrides. Cursor
workspaces get an always-applied .mdc rule. Claude Code, Gemini, Kiro, and
Copilot workspaces get their agent-specific instruction files alongside
AGENTS.md. For an Aider configuration in an unsupported YAML form, add the
printed rules path to the existing read setting.

These paths are for local agents. Codex Cloud instructions are managed
separately under Settings > Personalization > Custom instructions > Codex.

## Rules and skills

[Shared rules](rules/AGENTS.md) cover repository work, debugging, CI and
releases. [Bitzzdev rules](rules/bitzzdev.md) cover organization publishing.
Specialized workflows live in [skills](skills), including [Google SEO](skills/seo/SKILL.md),
Android, shaderpacks, incident response, and skill authoring.

The project ships as a source archive with a SHA-256 checksum. GitHub CI
validates the Markdown, tests native installs, and verifies the archived
installer before publishing a release.

If migrating from the old wrapper, launch your agent directly. On POSIX,
the optional --retire-legacy flag removes the installer-owned launcher.
With jq available, it also retires recognized watcher entries in local
settings. Remove separately created aliases from your shell configuration.
