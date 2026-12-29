# Supported tools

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
