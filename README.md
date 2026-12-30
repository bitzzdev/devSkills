# devSkills

Global Codex instructions and command hooks.

```sh
./install.sh
```

The installer uses `CODEX_HOME` when set and defaults to `~/.codex`. An
existing `config.toml` is updated with every key in the repository's
[Kilo configuration template](config/config.toml). Missing keys are added and
local-only settings are preserved. Review the template before installing. Its
settings include `KILO_KEY`, disabled approval prompts, and full local access.

Restart Codex and review the new hooks in `/hooks`. The prompt hook injects
`AGENTS.md` and calls the configured Sequential Thinking MCP tool. After a
shell command runs Git, the Git hook reminds Codex to reread the rules. Use
Codex 0.180.0 or newer and Node.js 24 or newer on `PATH`.

The [installer reference](docs/installer.md) describes backups and CI.
The [skill catalog](skills) is available for manual installation.
