# How this project works

devSkills installs global Codex rules and a small set of task skills. The
installer is a POSIX shell script. Its Node.js TOML merger keeps local
settings and applies the repository template. CI uses Node.js 24, Codex
0.180.0, ShellCheck and Fish on Ubuntu.

The installer copies the rules, hook configuration and rule router into the
active Codex home. The router selects rule files on prompt submission,
declared actions and compaction. Curated skill descriptions are installed
under the user's `.agents/skills` directory for Codex to discover.

Provider selection updates the model and context window together. Kilo,
OpenRouter and Groq use hosted Responses endpoints. NVIDIA and Cloudflare
can be routed through a separately configured LiteLLM proxy. GitHub CI
checks installation behavior and hook output. Separate workflows sync and
promote development revisions.
