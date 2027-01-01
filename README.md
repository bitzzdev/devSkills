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

Restart Codex and review the new hooks in `/hooks`. Each prompt, shell command
and file edit injects only the rule files that fit it. All rule files are restored
after compaction. An agent declares an action with a command such as
`echo "document"`, and the rules for that action are injected. The installer applies changes and removals made in
`config/config.toml` and keeps what Codex added, such as trust entries. Use
Codex 0.180.0 or newer and Node.js 24 or newer on `PATH`.

[devact](docs/devact.md) handles files and web pages for agents with Node.js only.

API errors are retried by a local proxy, which needs `RETRY_BASE_URL`; see
[Retry proxy](docs/installer.md#retry-proxy).

The [installer reference](docs/installer.md) describes backups and CI.
The installed [agent rules](rules/AGENTS.md) and their [rule files](rules/agent-rules/)
include requirements for planning, independent review, documentation,
promotion, and GitLab sync.
The [skill catalog](skills) is available for manual installation.
