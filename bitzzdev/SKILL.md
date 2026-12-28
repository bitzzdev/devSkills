---name: bitzzdev
description: GitHub/GitLab org publishing, write-access checks, and release promotion for managed bitzzdev projects.
personal: true---

# bitzzdev organization workflow

Publish managed repositories under the GitHub organization `bitzzdev` and
the GitLab group `bitzzdev`.

## Accounts per provider

- GitHub: `bitzzzdev` and `devlovescs` - both are members of the `bitzzdev`
  organization with write access. Authenticate `gh` as either account.
- GitLab: `bitzzzdev` only - owner (access_level 50) of the `bitzzdev` group.
  Authenticate `glab` as `bitzzzdev`.
- All listed accounts have access to the org/group on their corresponding
  remotes. Use `gh auth switch` (GitHub) or `glab auth login` (GitLab) to
  select the account with write access to the target project.

## Verify ownership and authentication

1. Verify the active member account with `gh auth status --hostname github.com`
   or `glab auth status --hostname gitlab.com`. Confirm the active login
   through the provider's user API when needed.
2. Verify write access to the exact project and branch. Confirm the owner is
   the GitHub organization `bitzzdev` or the GitLab group `bitzzdev` using
   repository metadata.
3. Use repository-local commit identity `bitzzdev <bitzzdev@gmail.com>` for
   managed commits unless the project specifies an identity.

## Publish and promote

- Push `dev` to both `github.com/bitzzdev/<repo>` via `gh` and
  `gitlab.com/bitzzdev/<repo>` via `glab`. After dev CI is green, promote
  `dev` -> `pre-prod` on all remotes, then sync every branch
  (`dev`, `pre-prod`, `prod`, `main`) on every remote.
- Promotion `pre-prod` -> `prod` requires explicit human verification and
  is never automatic.
- Use `push.sh [REMOTE] [--github-only|--gitlab-only]` for `dev` or
  `pre-prod`. Use `promote.sh --to pre-prod` after dev CI passes; use
  `promote.sh --to prod` after explicit human verification.
