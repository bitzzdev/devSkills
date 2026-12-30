# devSkills

Global instructions for coding agents, with a separate Bitzzdev CI policy.

## Install

From a checkout, run:

```sh
./install.sh --agent codex
./install.sh --agent codex --personal
./install.sh --agent codex --bitzzdev
```

On Windows, use `install.cmd` with the same options. Repeat `--agent NAME`
to select multiple clients. Omit it to install shared rules for all supported
clients. Use `--dry-run` to preview writes.

## Dynamic flags

Every JSON file in `flags/` defines an installer flag `--<name>`. The flag's
`commands` array tells the installer what to do:
- `mcp` — install MCP servers globally
- `personal-skills` — write personal skill markdown files
- `personal-hooks` — add post-write review hooks to the agent's hooks.json

`config/personal.json` lists the personal skill markdown files. Defaults to
`rules/bitzzdev.md`. Add or remove paths here to change which MD files are
installed as personal skills when `--personal` or a flag with `personal-skills`
is used.

The `--bitzzdev` flag requires `--agent codex` and installs MCP servers,
writes `rules/bitzzdev.md` as the personal rules file, and adds post-write
review hooks.

## Post-write review hooks

When running with `--personal` or `--bitzzdev`, a `PostToolUse` hook fires on
`Write|Edit|apply_patch` and scans the written file for writing-rule
violations: em dashes (—) and emojis. Violations are reported as additional
context so the agent can fix them before continuing. Hyphens (-) and colons
(:) are permitted; em dashes and emojis are not.

## Standard Codex install

A standard Codex install adds the shared [AGENTS.md](rules/AGENTS.md) to
`developer_instructions` in `$CODEX_HOME/config.toml` and installs a
`UserPromptSubmit` hook to print the shared rules. Existing user text and TOML
settings are preserved. The installer removes the old managed DevSK MCP
registration from Codex when it matches the legacy format.

`--personal` also puts the [Bitzzdev rules](rules/bitzzdev.md) in
`developer_instructions` and adds a `PreToolUse` hook. For recognized local
build, test, and dependency-install commands, the hook denies the shell call
and prints the personal rules. Run the installer again without `--personal`
to remove the managed guard and personal developer instructions.

Restart the agent after installing. In Codex, review and trust the new hooks
in `/hooks`. On Linux and macOS, the Codex, Claude, and Copilot hooks require
`jq`. The guard covers common direct commands and shell chains. It is a
command matcher, so commands generated inside other scripts are outside its
coverage.

## Client configuration

| Client | Shared rules | Prompt hook |
|---|---|---|
| Codex | `~/.codex/config.toml` and global `AGENTS.md` or existing `AGENTS.override.md` | UserPromptSubmit |
| Claude Code | `~/.claude/CLAUDE.md` | UserPromptSubmit |
| OpenCode | `~/.config/opencode/AGENTS.md` | Global plugin |
| GitHub Copilot CLI | `~/.copilot/copilot-instructions.md` | userPromptTransformed |
| Kilo | `~/.config/kilo/AGENTS.md`, referenced by Kilo configuration | |
| Pi | `~/.pi/agent/AGENTS.md` | |
| Gemini CLI and Antigravity | `~/.gemini/GEMINI.md` | |
| Kiro | `~/.kiro/steering/devskills.md` | |
| Windsurf | `~/.codeium/windsurf/memories/global_rules.md` | |
| Aider | `~/.config/agent-skills/AGENTS.md`, referenced by `~/.aider.conf.yml` | |
| Cursor | Paste `~/.config/agent-skills/cursor-user-rules.md` into Cursor User Rules | |

The installer writes user-level configuration. The [skill catalog](skills)
is available in the checkout. Codex Cloud custom instructions are managed in
Settings > Personalization > Custom instructions > Codex.

## Commands in flags

Flag JSON files list exact shell commands in the `commands` array. The installer
runs each entry as-is. Commands starting with `sudo` are run with elevated
privileges (e.g. global npm installs). Special keywords: `personal-skills` and
`personal-hooks` set personal mode.

Example:
```json
{
  "name": "bitzzdev",
  "commands": ["sudo npm install -g @modelcontextprotocol/server-filesystem @modelcontextprotocol/server-sequential-thinking", "personal-skills", "personal-hooks"],
  "personal_skills": ["rules/bitzzdev.md"],
  "personal_config": "config/personal.json"
}
```
