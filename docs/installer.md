# Codex installer

Run `sh /path/to/devSkills/install.sh` from a checkout. The script accepts
no options and installs files in `CODEX_HOME` or `~/.codex`.

| Installed file | Source |
|---|---|
| `AGENTS.md` | `rules/AGENTS.md` |
| `hooks.json` | `hooks/hooks.json` |
| `scripts/gitPostHook.mjs` | `scripts/gitPostHook.mjs` |
| `config.toml` | `config/config.toml` |

Changed files are backed up beside the destination with a
`.devskills-backup.*` suffix. Fresh and existing installations both receive
an exact copy of `config/config.toml`. Any local-only settings stay in the
backup. If the installed file already matches, the installer skips it.
The template places `additional_developer_instructions` and
`model_instructions_file` first and points them to `AGENTS.md` beside the
installed config. Codex resolves the file relative to the config directory.
The prompt hook reads the installed rules from `CODEX_HOME` when set.

Start a new Codex session and trust the installed hooks in `/hooks`.
The prompt hook prints the global rules and calls Sequential Thinking with
a fixed checklist. Codex starts the server from the configured `npx`
command, which can download the package on first use. The Git hook uses Node.js to
recognize Git in the tool input and return a reminder. The CI smoke test
checks exact copies on fresh installations and upgrades, backup recovery,
hook configuration, and command hooks
from a temporary Codex home. It requires no model credentials.
