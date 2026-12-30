# devSkills Installer Reference

## Dynamic flags

Every JSON file in `flags/` defines an installer flag `--<name>`. The flag's
`commands` array lists exact shell commands to run. Commands starting with
`sudo` run with elevated privileges (e.g. global npm installs). Special
keywords: `personal-skills` and `personal-hooks` set personal mode.

| Command | Meaning |
|---|---|
| `personal-skills` | Set personal mode (writes personal skill markdown files) |
| `personal-hooks` | Set personal mode (adds personal prompt hooks) |

The `config` array writes content to specified files (e.g. MCP servers to
`config.toml`). Each entry has `file` (target path) and `content` (text to
append). Variables like `$codex` and `$config` are substituted.

### Example: `flags/bitzzdev.json`

```json
{
  "name": "bitzzdev",
  "description": "Install Bitzzdev personal rules with MCP servers",
  "requires_agent": "codex",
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

`requires_agent` is optional. If set, the flag requires `--agent <name>`.

## `--bitzzdev` flag

Requires `--agent codex`. Installs:
1. MCP servers globally (`sudo npm install -g`)
2. `rules/bitzzdev.md` as the personal rules file in `$config/agent-skills/`
3. MCP server configuration in `$codex/config.toml`

## Installer options

| Option | Meaning |
|---|---|
| `--agent NAME` | Select client (codex, claude, opencode, kilo, pi, gemini, copilot, cursor, windsurf, aider) |
| `--personal` | Enable Codex personal mode (requires `--agent codex`) |
| `--no-personal` | Disable Codex personal mode |
| `--dry-run` | Preview changes without writing |
| `--<flag>` | Any dynamic flag from `flags/` (e.g. `--bitzzdev`) |
| `--help` | Show usage |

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
