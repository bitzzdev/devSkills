# devSkills

Global Codex instructions and command hooks.

```sh
./install.sh
```

The installer uses `CODEX_HOME` when set and defaults to `~/.codex`. It
copies the repository's [config.toml](config/config.toml) byte for byte and
backs up any existing config that differs. The new file uses only the
settings in the template, including `KILO_KEY`, disabled approval prompts,
and full local access.

Restart Codex and review the new hooks in `/hooks`. The prompt hook injects
`AGENTS.md` and calls the configured Sequential Thinking MCP tool. After a
shell command runs Git, the Git hook reminds Codex to reread the rules. Use
Codex 0.180.0 or newer and Node.js 24 or newer on `PATH`.

The [installer reference](docs/installer.md) describes backups and CI.
The installed [agent rules](rules/AGENTS.md#13-promotion-and-gitlab-sync-workflows)
include the requirements for promotion and GitLab sync.
The [skill catalog](skills) is available for manual installation.
