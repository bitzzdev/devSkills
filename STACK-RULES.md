# Supported tools

The installer uses the [Codex config](https://developers.openai.com/codex/config-reference)
template as the base and uses `@decimalturn/toml-patch` 3.3.7 to insert local-only TOML keys.
The dependency-free release bundle and MIT license are vendored under
`scripts/vendor/toml-patch`, so upgrades need no package download.
CI pins Codex 0.180.0 and uses Node.js 24.
In Codex 0.180.0, relative paths in the
[user config layer](https://github.com/openai/codex/blob/rust-v0.180.0/codex-rs/config/src/loader/mod.rs)
resolve against the config directory.
In Codex 0.180.0, [replacing compacted history](https://github.com/openai/codex/blob/rust-v0.180.0/codex-rs/core/src/session/mod.rs)
queues `SessionStart` with source `compact`. This event accepts rules as model
context. The separate [PostCompact schema](https://github.com/openai/codex/blob/rust-v0.180.0/codex-rs/hooks/schema/generated/post-compact.command.output.schema.json)
supports only common hook controls and status messages.

The POSIX installer uses sh, Node.js, and standard file utilities.
Git Bash on Windows is supported by the `devact.cmd` launcher. The headless
installer tests use Ubuntu, ShellCheck, jq, and Fish. The provider selector
sets Codex's Responses provider, model, and context window together.
[Provider setup](docs/providers.md) lists the hosted routes and optional
LiteLLM bridge, including their credential and quota requirements.
GitHub workflow runs handle promotion and GitLab sync.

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
