# devSkills

Global Codex instructions and command hooks.

```sh
./install.sh
```

The installer uses `CODEX_HOME` when set and defaults to `~/.codex`. It
uses the repository's [config.toml](config/config.toml) as the template for
key order and values, then adds settings found only in the installed config.
Both instruction keys stay at the top. A differing original is backed up.
The template's Kilo, approval, and sandbox settings apply on reinstall.

Restart Codex and review the new hooks in `/hooks`. The prompt hook injects
`AGENTS.md` and calls Sequential Thinking through an adapter that returns
valid Codex hook output. The same handlers run before the main session
continues after compaction. After a shell command runs Git, the Git hook
reminds Codex to reread the rules. Use
Codex 0.180.0 or newer and Node.js 24 or newer on `PATH`.

The [installer reference](docs/installer.md) describes backups and CI.
The installed [agent rules](rules/AGENTS.md#13-promotion-and-gitlab-sync-workflows)
include requirements for planning, independent review, documentation,
promotion, and GitLab sync.
The [skill catalog](skills) is available for manual installation.
