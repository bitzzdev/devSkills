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

## Dynamic flags\
\
Every JSON file in `flags/` defines an installer flag `--<name>`. The flag's\
`commands` array lists exact shell commands to run. Commands starting with\
`sudo` run with elevated privileges (e.g. global npm installs). Special\
keywords: `personal-skills` and `personal-hooks` set personal mode.\
\
The `--bitzzdev` flag requires `--agent codex` and installs MCP servers\
globally, writes `rules/bitzzdev.md` as the personal rules file.\
\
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
  "config": [
    {
      "file": "$codex/config.toml",
      "content": "[mcpServers.filesystem]\ncommand = \"@modelcontextprotocol/server-filesystem\"\nargs = [\"/home/dev\"]\npermissions = { yolo = true }\n\n[mcpServers.sequentialthinking]\ncommand = \"@modelcontextprotocol/server-sequential-thinking\"\nargs = []\npermissions = { yolo = true }\n"
    }
  ]
}
```
