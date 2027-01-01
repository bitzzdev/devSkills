# Codex installer

Run `sh /path/to/devSkills/install.sh` from a checkout. The script accepts
no options and installs files in `CODEX_HOME` or `~/.codex`.

| Installed file | Source |
|---|---|
| `AGENTS.md` | `rules/AGENTS.md` |
| `agent-rules/*.md` | `rules/agent-rules/*.md` |
| `hooks.json` | `hooks/hooks.json` |
| `scripts/gitPostHook.mjs` | `scripts/gitPostHook.mjs` |
| `scripts/rules.mjs` | `scripts/rules.mjs` |
| `scripts/retryProxy.mjs` | `scripts/retryProxy.mjs` |
| `config.toml` | `config/config.toml` |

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
The template places `additional_developer_instructions` and
`model_instructions_file` first and points them to `AGENTS.md` beside the
installed config. Codex resolves the file relative to the config directory.
The prompt hook reads the installed rules from `CODEX_HOME` when set.

Start a new Codex session and trust the installed hooks in `/hooks`.
`AGENTS.md` holds the rules that always apply and an index of the files in
`agent-rules/`. Hooks inject only the files that fit the action.
`scripts/rules.mjs` selects them by context or file name, for example
`node rules.mjs push` or `node rules.mjs git ci`. The context map is at the
top of that script. The tool
hook runs after shell commands and `apply_patch`. The CI smoke test requires
no model credentials.

An agent declares its next action with a lone `echo`, for example
`echo "document"` or `echo "push"`. The tool hook injects the matching rules.
The words are listed in `rules/AGENTS.md` under Declaring actions.

The last installed template is kept in `.devskills-config.toml`. A key that
was removed from the repository template since then is removed from the
installed config. Other local keys, such as project and hook trust, are kept.

`SessionStart` with the `compact` matcher restores every rule file
after compaction. Codex 0.180.0 skips this event for native subagents.

## Retry proxy

Set `RETRY_BASE_URL` to the API address before starting Codex, for example in
your shell profile:

```sh
export RETRY_BASE_URL="https://ai-gateway.kilo.ai/api/v1"
```

Codex cannot set the delay between retries, so the Kilo provider points to
`scripts/retryProxy.mjs` on `127.0.0.1:47821`. The prompt hook starts it in
the background, so the hook has to be trusted in `/hooks`.

For a failed model call it makes 5 retries 30 seconds apart, waits 5 minutes,
then retries every 30 seconds until the call works. Network errors, HTTP 408,
429 and 5xx, and error events sent before any output are retried. Other
errors, such as a wrong key or a full context window, go to Codex. Pressing
Esc in Codex stops the retries. Each one is written to
`retry-proxy.log` in `CODEX_HOME`.

The proxy keeps running after Codex exits. After a change of `RETRY_BASE_URL`
or an update of the script, stop
it with `pkill -f "retryProxy.mjs serve"`; the next prompt starts it again.
