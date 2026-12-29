# Agent rules

## Work in the repository

- Read the closest project instructions and any checkpoint before editing. Check the active branch, recent history, and working tree. Preserve existing user changes.
- Use the smallest complete change. Verify assumptions against the project, follow the normal entry points, and consider adjacent improvements when they help the requested task.
- Review your diff before committing. Run the project's focused tests, build, lint, and validation as applicable. Record the checks actually run and their results.
- Record standing project decisions in its instructions or rules file. Keep project writing clear and factual.
- Keep working through recoverable failures. Report a concrete blocker if access, authorization, or evidence is missing.

## Debugging

- Capture the exact failure, exit status, affected file, and tool version. Reproduce failures with the relevant command when practical.
- Check the matching official docs, release notes, or maintainer issues before changing behavior based on an unfamiliar error.
- Fix the root cause and rerun the failing command. Run nearby checks for regressions. Keep existing validation gates in place.

## Git, CI, and releases

- Review staged changes for secrets before committing or pushing. Use configured credentials and platform secret stores. Never print or commit credential values.
- Before an authorized push, verify write access with the appropriate authenticated CLI, such as gh for GitHub or glab for GitLab. Verify Vercel authentication only for Vercel work.
- For repository work, check the signed-in CLI usernames with `gh api --hostname github.com user --jq .login` and `glab api --hostname gitlab.com user | jq -r .username` where available. If either username is `bitzzdev`, `bitzzzdev`, or `devlovescs`, read the Bitzzdev repository rules before choosing remotes or branches. Find them in the installed instructions below or in `rules/bitzzdev.md` in the devSkills checkout.
- Use the CI provider configured for the repository. Watch the run for the exact commit being shipped. Diagnose failed jobs, fix their cause, and rerun validation.
- Follow the repository's branch and release policy. Verify release artifacts and documented install commands. Obtain explicit authorization for a production promotion or a destructive Git operation.

## Use installed skills on demand

Use the agent's skill discovery to find and read the matching SKILL.md before work that needs a specialized workflow. When native discovery is unavailable, look in the installed shared skills directory at ~/.agents/skills/. Load only the relevant skill and the references it needs.

Examples include seo for search visibility, android-dev for native Android, iris-shader for shaderpacks, and skill-creator for authoring reusable skills.
