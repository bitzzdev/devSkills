# devSkills

Canonical agent rules live in agent-instructions/AGENTS.md. Read it first on
every substantive task; it is enforced by devsk verify + git hooks.

IF a baseline trigger matches (see canonical rules), load the matching
SKILL.md on demand and read only what applies. No skill is always-on by name.

Tool-specific files (CLAUDE.md, CODEX.md, OPENCODE.md, GEMINI.md, COPILOT.md,
CURSOR.md, KIRO.md) are thin pointers to this repo; they add only genuine
tool-specific syntax or hooks.

Quick commands:
- devsk verify          run scan.py + validate_skills.py + secret + commit-msg checks
- devsk init [PATH]     register a workspace and install skills + hooks
- git commit            pre-commit runs devsk verify --staged; commit-msg lints the message
- git push              pre-push blocks --force and direct prod pushes
