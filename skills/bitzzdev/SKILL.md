---
name: bitzzdev
description: GitHub/GitLab org publishing, write-access checks, CI watch-to-promote, and cross-remote sync for bitzzdev-managed projects.
trigger: managed bitzzdev repository work (personal, MUST USE when bitzzdev/bitzzzdev/cli auth detected)
personal: true
---



## Do
- Detect gh/glab CLI sign-in: bitzzdev or bitzzzdev on GitHub, bitzzdev on GitLab
- For bitzzdev-owned repos: push as bitzzdev (bitzzdev@gmail.com) via gh to github.com/bitzzdev/<repo> and via glab to gitlab.com/bitzzdev/<repo>
- For bitzzzdev-owned repos: push as bitzzzdev (bitzzzdev@gmail.com) via gh to github.com/bitzzzdev/<repo>; GitLab only has bitzzdev account
- Use gh auth switch (GitHub) or glab auth login (GitLab) to select an account with write access before each push
- Always create missing repos on all remotes using gh repo create / glab repo create
- Push dev branch first to all 3 remotes: github=bitzzdev/<repo>, github=bitzzzdev/<repo>, gitlab=bitzzdev/<repo>
- Watch dev CI on the exact SHA; if green, promote dev -> pre-prod on all remotes; if red, fix until green then re-push
- Sync every branch (dev, pre-prod, prod, main) on every remote after each promote
- pre-prod -> prod requires explicit human verification only, never automatic
- Never force-push or rewrite shared history; never push secrets

## Don't
- Do not push directly to prod without explicit human verification
- Do not force-push or rewrite shared history
- Do not push secrets or credentials to any remote
- Do not skip CI watch before promoting dev to pre-prod
