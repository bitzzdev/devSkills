# devSkills

Global Codex instructions, command hooks, and skills.

```sh
./install.sh
```

Configuration is installed in `CODEX_HOME` or `~/.codex`. A differing
original is backed up. The repository's [config.toml](config/config.toml)
sets the defaults. Local settings such as trust entries are kept.

Kilo is selected on a fresh install. To save a different provider, run
`./install.sh --provider openrouter` and start a new Codex session. The
selection is kept on ordinary reinstalls. [Provider setup](docs/providers.md)
covers available choices, free-tier quotas, the local bridge, and the
optional `fishEnv.fish` credential helper.

Restart Codex and review the new hooks in `/hooks`. Each prompt, shell command
and file edit injects only the rule files that fit it. All rule files are restored
after compaction. An agent declares an action with a command such as
`echo "document"`, and the rules for that action are injected. The installer applies changes and removals made in
`config/config.toml` and keeps what Codex added, such as trust entries. Use
Codex 0.180.0 or newer and Node.js 24 or newer on `PATH`.

[devact](docs/devact.md) handles files and web pages for agents with Node.js only.

The [installer reference](docs/installer.md) describes backups and CI.
The installed [agent rules](rules/AGENTS.md) and their [rule files](rules/agent-rules/)
include requirements for planning, independent review, documentation,
promotion, and GitLab sync. The [curated skills](skills/curated) are installed
for use on matching tasks. The rest of the [skill catalog](skills) is
available for manual installation.
[How this project works](docs/explanation.md).
[Upstream credits](CREDITS.md).
