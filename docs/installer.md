# Codex installer

Run `sh /path/to/devSkills/install.sh` from a checkout. The script accepts
no options and installs files in `CODEX_HOME` or `~/.codex`.

| Installed file | Source |
|---|---|
| `AGENTS.md` | `rules/AGENTS.md` |
| `hooks.json` | `hooks/hooks.json` |
| `scripts/gitPostHook.mjs` | `scripts/gitPostHook.mjs` |
| `config.toml`, if missing | `config/config.toml` |

Changed files are backed up beside the destination with a
`.devskills-backup.*` suffix. Identical files are skipped. Existing
`config.toml` files stay in place, including their provider and sandbox
settings. For a fresh installation, review the repository template before
launching Codex. It uses Kilo's [OpenAI-compatible gateway](https://kilo.ai/docs/gateway/api-reference)
at `https://ai-gateway.kilo.ai/api/v1` and grants full local access.

Start a new Codex session and trust the installed hooks in `/hooks`.
The prompt hook prints the global rules. The Git hook uses Node.js to
recognize Git in the tool input and return a reminder. The CI smoke test
runs both hooks from a temporary Codex home and uses synthetic input.
It requires no model credentials.
