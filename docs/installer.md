# Codex installer

Run `sh /path/to/devSkills/install.sh` from a checkout. Configuration is
installed in `CODEX_HOME` or `~/.codex`. A provider can be selected with
`--provider`. The option and its prerequisites are covered in
[provider setup](providers.md).

| Installed file | Source |
|---|---|
| `AGENTS.md` | `rules/AGENTS.md` |
| `agent-rules/*.md` | `rules/agent-rules/*.md` |
| `hooks.json` | `hooks/hooks.json` |
| `scripts/gitPostHook.mjs` | `scripts/gitPostHook.mjs` |
| `scripts/rules.mjs` | `scripts/rules.mjs` |
| `scripts/devAct.mjs` | `scripts/devAct.mjs` |
| `config.toml` | `config/config.toml` |
| `$HOME/.agents/skills/<name>/SKILL.md` | `skills/curated/<name>/SKILL.md` |

Changed files are backed up beside the destination with a
`.devskills-backup.*` suffix. A fresh installation receives the original
`config/config.toml`. For an upgrade, the installer starts from the
repository template and adds local-only keys, including keys within
shared tables. Matching keys take their values and order from the template.
For example, the repository controls `model_providers.kilo.base_url` and
a locally configured `model_providers.kilo.websocket_connect_timeout_ms` is preserved.
Whole values such as arrays follow the template when both files define
them. The original layout and comments of the local file are available in
the backup. An unreadable or invalid existing config is left in place.
`model_instructions_file` is set to `AGENTS.md` beside the installed config.
The file is resolved relative to that directory. The provider choice is
kept when it names a configured choice. Its model and context window use
that provider's repository defaults.

Start a new Codex session and trust the installed hooks in `/hooks`.
`AGENTS.md` holds the rules that always apply and an index of the files in
`agent-rules/`. Hooks inject only the files that fit the action.
`scripts/rules.mjs` selects them by context or file name, for example
`node rules.mjs push` or `node rules.mjs git ci`. The context map is at the
top of that script. The tool
hook runs after shell commands and `apply_patch`. The CI smoke test requires
no model credentials.

The writing and code-quality rules are included in prompt, editing, and
documentation contexts. Scoped skills are discovered through Codex's
normal skill loader and used when they match a task.
Source acknowledgments are published in the checkout's [credits file](../CREDITS.md).

An agent declares its next action with a lone `echo`, for example
`echo "document"` or `echo "push"`. The tool hook injects the matching rules.
The words are listed in `rules/AGENTS.md` under Declaring actions.

The last installed template is kept in `.devskills-config.toml`. A key that
was removed from the repository template since then is removed from the
installed config. Other local keys, such as project and hook trust, are kept.

`SessionStart` with the `compact` matcher restores every rule file
after compaction. Codex 0.180.0 skips this event for native subagents.
