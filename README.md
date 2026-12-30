# devSkills

Global Codex instructions and command hooks.

```sh
./install.sh
```

The installer uses `CODEX_HOME` when set and defaults to `~/.codex`. An
existing `config.toml` is preserved. A fresh installation receives the
repository's [Kilo configuration template](config/config.toml). The template
uses `KILO_KEY`, disables approval prompts, and grants full local access.
Review it before using a fresh installation.

Restart Codex and review the new hooks in `/hooks`. The prompt hook injects
`AGENTS.md`. After a shell command runs Git, the Git hook reminds Codex to
reread the rules. The Git hook requires Node.js on `PATH`.

The [installer reference](docs/installer.md) describes backups and CI.
The [skill catalog](skills) is available for manual installation.
