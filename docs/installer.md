# Codex installer

Run `sh /path/to/devSkills/install.sh` from a checkout. The script accepts
no options and installs files in `CODEX_HOME` or `~/.codex`.

| Installed file | Source |
|---|---|
| `AGENTS.md` | `rules/AGENTS.md` |
| `hooks.json` | `hooks/hooks.json` |
| `scripts/gitPostHook.mjs` | `scripts/gitPostHook.mjs` |
| `scripts/injectRules.mjs` | `scripts/injectRules.mjs` |
| `scripts/sequentialThinking.mjs` | `scripts/sequentialThinking.mjs` |
| `config.toml` | `config/config.toml` |
| `quiet.config.toml` | `config/quiet.config.toml` |

Changed files are backed up beside the destination with a
`.devskills-backup.*` suffix. A fresh installation receives the original
`config/config.toml`. For an upgrade, the installer starts from the
repository template and adds local-only keys, including keys within
shared tables. Matching keys take their values and order from the template.
For example, the repository controls `model_providers.kilo.base_url` and
a locally configured `model_providers.kilo.request_max_retries` is preserved.
Whole values such as arrays follow the template when both files define
them. The original layout and comments of the local file are available in
the backup. An unreadable or invalid existing config is left in place.
The template places `model_instructions_file` first and points it to
`AGENTS.md` beside the installed config. Codex resolves the file relative
to the config directory.
The prompt hook runs `injectRules.mjs` to print the global rules to stdout
so any agent receives the context when hooks fire.

Start a new Codex session and trust the installed hooks in `/hooks`.
The prompt hook prints the global rules and calls Sequential Thinking with
a fixed checklist. The adapter launches the server with `npx` and changes
the hook call's text reply to Codex's continuation response. Ordinary calls
keep the server response. The package can download on first use. The Git hook uses Node.js to
recognize Git in the tool input and return a reminder. The CI smoke test
checks fresh installation, upgrade ordering, preserved settings, backups,
hook configuration, and command hooks
from a temporary Codex home. It requires no model credentials.

The same two handlers run through `SessionStart` with the `compact` matcher
before the primary session continues after compaction. Both manual and
automatic compaction can queue this event. Codex 0.180.0 skips this event
for native subagents. The installer test compares the configured handlers
and runs the shared rules command with a synthetic compaction event.
