# Claude Code

Follow AGENTS.md (canonical source: agent-instructions/AGENTS.md). Skills load
strictly on demand; none is always-on.

Hooks (enforce, do not nag): PreToolUse Bash blocks `git push --force` and
direct prod pushes; PostToolUse Edit/Write runs scan.py on the changed file;
Stop runs devsk verify --changed before completion.
