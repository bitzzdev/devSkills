# Git and repositories

## 2. Repositories and Git safety

- Counterparts on both hosts must be confirmed: `bitzzdev/<repo>` maps to `bitzzdev/<repo>`, `xehhq/<repo>` to `xehhq/<repo>`.
- Authenticated `gh` and `glab` must be used, and write access verified.
- Changes are pushed to GitHub, and CI syncs them to GitLab (section 13).
- `dev`, `pre-prod` and `prod` must exist on every remote. Missing branches are created before a push.
- History and existing branches must be preserved. Shared history is never rewritten, and force-pushes are forbidden.
- Diverged remote branches are fetched and integrated by fast-forward or merge. Source trees must be verified as matching, and only forward-moving revisions pushed.
