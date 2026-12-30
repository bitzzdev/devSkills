# devSkills Installer Reference

## Dynamic flags

Every JSON file in `flags/` defines an installer flag `--<name>`. The flag's
`commands` array tells the installer what to do:

| Command | Meaning |
|---|---|
| `mcp` | Install MCP servers globally (`@modelcontextprotocol/server-filesystem`, `@modelcontextprotocol/server-sequential-thinking`) |
| `personal-skills` | Write personal skill markdown files listed in `config/personal.json` |
| `personal-hooks` | Add post-write review hooks to the agent's hooks.json |

### Example: `flags/bitzzdev.json`

```json
{
  "name": "bitzzdev",
  "description": "Install Bitzzdev personal rules with MCP servers and post-write review hooks",
  "requires_agent": "codex",
  "commands": ["mcp", "personal-skills", "personal-hooks"],
  "personal_skills": ["rules/bitzzdev.md"],
  "personal_config": "config/personal.json"
}
```

`requires_agent` is optional. If set, the flag requires `--agent <name>`.

## `config/personal.json`

Lists the personal skill markdown files. Defaults to `["rules/bitzzdev.md"]`.

```json
{
  "default": ["rules/bitzzdev.md"],
  "skills": ["rules/bitzzdev.md"],
  "description": "Personal skill markdown files. Add or remove paths here."
}
```

Add or remove paths to change which MD files are installed as personal skills
when `--personal` or a flag with `personal-skills` is used.

## `--bitzzdev` flag

Requires `--agent codex`. Installs:
1. MCP servers globally (`npm install -g`)
2. `rules/bitzzdev.md` as the personal rules file in `$config/agent-skills/`
3. Post-write review hooks in Codex `hooks.json`

## Post-write review hooks

When running with `--personal` or `--bitzzdev`, a `PostToolUse` hook fires on
`Write|Edit|apply_patch` and scans the written file for writing-rule
violations:

| Violation | Rule |
|---|---|
| Em dash (U+2014, —) | Not permitted; use hyphen (-) or colon (:) |
| Emoji | Not permitted in project writing |

Violations are reported as hook additional context (non-blocking), so the
agent can fix them before continuing.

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
  "personal_config": "config/personal.json"
}
```
