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
`.devskills-backup.*` suffix. A fresh installation copies the template. For
an existing installation, matching keys are replaced, missing keys are added,
and keys found only in the local file are preserved, including siblings
within an existing table. For example, the template updates
`model_providers.kilo.base_url` and leaves a local
`model_providers.kilo.request_max_retries` in place. Array values defined in
the template are replaced in full. The installer edits a temporary copy
using Codex's App Server and commits the result after a successful merge.

Start a new Codex session and trust the installed hooks in `/hooks`.
The prompt hook prints the global rules and calls Sequential Thinking with
a fixed checklist. Codex starts the server from the configured `npx`
command, which can download the package on first use. The Git hook uses Node.js to
recognize Git in the tool input and return a reminder. The CI smoke test
checks the fresh and upgrade paths, hook configuration, and command hooks
from a temporary Codex home. It requires no model credentials.
