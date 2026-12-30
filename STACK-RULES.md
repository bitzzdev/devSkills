# Supported tools

The installer uses the [Codex config](https://developers.openai.com/codex/config-reference)
template as the base and uses `@decimalturn/toml-patch` 3.3.7 to insert local-only TOML keys.
The dependency-free release bundle and MIT license are vendored under
`scripts/vendor/toml-patch`, so upgrades need no package download.
CI pins Codex 0.180.0 and uses Node.js 24. The
`additional_developer_instructions` setting requires orchestrator support.
In Codex 0.180.0, relative paths in the
[user config layer](https://github.com/openai/codex/blob/rust-v0.180.0/codex-rs/config/src/loader/mod.rs)
resolve against the config directory.
Codex loads the Sequential Thinking server
from `mcp_servers` before the [prompt MCP hook](https://developers.openai.com/codex/hooks)
can call it. Codex parses the MCP text block against the
[prompt-hook output schema](https://github.com/openai/codex/blob/rust-v0.180.0/codex-rs/hooks/schema/generated/user-prompt-submit.command.output.schema.json).
The adapter supplies a continuation response for the automatic call. The server
documents its [tool schema and Node.js requirement](https://github.com/modelcontextprotocol/servers/tree/main/src/sequentialthinking).

In Codex 0.180.0, [replacing compacted history](https://github.com/openai/codex/blob/rust-v0.180.0/codex-rs/core/src/session/mod.rs)
queues `SessionStart` with source `compact`. This event accepts rules as model
context. The separate [PostCompact schema](https://github.com/openai/codex/blob/rust-v0.180.0/codex-rs/hooks/schema/generated/post-compact.command.output.schema.json)
supports only common hook controls and status messages.

The POSIX installer uses sh, awk, standard file utilities, and either sha256sum
or shasum. The Windows installer starts in CMD and uses Windows PowerShell
for preserving existing configuration and applying atomic file updates.

The optional legacy JSON cleanup and organization publishing require jq.
Organization publishing uses authenticated gh and glab. CI runs the portable
installer on Linux and the CMD installer on Windows.

## Native instruction references

- [Codex instructions](https://developers.openai.com/codex/guides/agents-md/)
- [Claude Code memory](https://code.claude.com/docs/en/memory)
- [OpenCode rules](https://opencode.ai/docs/rules/)
- [Kilo custom rules](https://kilo.ai/docs/customize/custom-rules)
- [Gemini instructions](https://geminicli.com/docs/cli/gemini-md/)
- [Kiro steering](https://kiro.dev/docs/steering/)
- [Cursor rules](https://cursor.com/docs/context/rules)
- [Antigravity rules](https://antigravity.google/docs/rules-workflows)
- [Aider configuration](https://aider.chat/docs/config/aider_conf.html)
