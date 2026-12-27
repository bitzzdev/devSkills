<!-- BEGIN SHARED SKILLS INSTRUCTIONS -->
Baseline rules (always on, enforced by devsk verify + git hooks):
- IF changing code or config -> run code-review on your own diff before committing.
- IF a command fails (build/lint/test/CI) -> read error-docs-lookup, search the exact error, open versioned docs, fix root cause.
- IF writing project-facing text -> use human-writing: passive, impersonal, no emoji, no em/en dashes.
- IF a user statement sounds like a rule (should/must/always/never) -> save it to RULES.md immediately, before committing.
- IF starting work in a git repo -> read context-rich-commits checkpoint + latest history first.
- IF pushing -> verify gh/glab account is bitzzdev with write access; identity bitzzdev <bitzzdev@gmail.com>; push dev to github.com/bitzzdev/devSkills via gh and to gitlab.com/bitzzdev/devSkills via glab.
- IF dev CI is green -> promote dev -> pre-prod on all remotes, then sync every branch (dev, pre-prod, prod, main) on every remote.
- IF dev CI is red -> fix until green (error-docs-lookup + debug-and-fix), re-push to dev, re-watch CI; loop until green.
- IF pre-prod -> prod -> explicit human verification only, never automatic.
- CI: run fast local checks (devsk verify, scan.py, unit tests) before committing; GitHub Actions on dev is the authoritative gate.

Skills (load strictly on demand):
- No skill is always-on by name. When a baseline trigger matches, load the matching SKILL.md and read only what applies. Move long guides into references/ (never eagerly loaded).
<!-- END SHARED SKILLS INSTRUCTIONS -->
