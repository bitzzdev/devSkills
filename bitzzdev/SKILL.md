---
name: bitzzdev
description: GitHub and GitLab organization publishing, account and write-access checks, mirror synchronization, and release promotion for managed bitzzdev projects. Use for repository work when explicitly installed.
personal: true
---

# bitzzdev organization workflow

Publish managed repositories under the GitHub organization `bitzzdev` and
the GitLab group `bitzzdev`. Use the corresponding project on each provider. For this skills repository, GitHub `bitzzdev/devSkills` on
`dev` is the source and the only publication destination.

## Check for skill folder updates

Run `git status --short --branch` in the shared checkout. When network access
is available, check the current `dev` revision from
`https://github.com/bitzzdev/devSkills.git`. Preserve local changes and use
the installed copy when the source is unavailable.

## Verify ownership and authentication

1. Verify the active member account with `gh auth status --hostname github.com`
   or `glab auth status --hostname gitlab.com` for each provider in scope.
   Confirm the active login through the provider's user API when needed.
   The organization or group owns the repository. An authorized member
   account authenticates the push.
2. Verify write access to the exact project and branch. Confirm the owner is
   the GitHub organization `bitzzdev` or the GitLab group `bitzzdev` using
   repository metadata. Verify the configured fetch and push URLs and
   distinguish a confirmed missing project from an access denial.
3. Use repository-local commit identity `bitzzdev <bitzzdev@gmail.com>` for
   managed commits unless the project specifies an identity. Preserve
   existing authorship and history.

## Publish and promote

- Follow the user's destination and branch scope. For a normal authorized
  push to a managed project, use both verified organization destinations
  when both are in scope. A confirmed missing repository can be created
  under the organization or group when repository creation is authorized.
- Discover the same-slug counterpart under `bitzzdev` even when only one
  remote is configured locally. Verify shared Git history before treating
  a discovered repository as the same project. If the verified counterpart
  has a different slug, lives in a GitLab subgroup, or is empty, record its
  path with `git config --local devsk.githubProject bitzzdev/REPO` or
  `git config --local devsk.gitlabProject bitzzdev/GROUP/PROJECT`.
- Preflight both requested destinations before writing. Push the same SHA
  and branch, then verify each result. Use the authenticated `gh` Git
  credential helper for GitHub HTTPS and the authenticated `glab` Git
  credential helper for GitLab HTTPS. Scope each helper to its host and
  keep credentials out of command arguments and output.
- Use `push.sh [REMOTE] [--github-only|--gitlab-only]` for `dev` or
  `pre-prod`. The selected remote must identify the intended project under
  `bitzzdev`. The script scopes the write to the current branch.
- Use `promote.sh --to pre-prod` after the exact `dev` SHA passes required
  GitHub CI. Use `promote.sh --to prod` after explicit human verification
  of `pre-prod`. Both commands accept the same provider filters.
- Use ordinary fast-forward pushes. Stop on divergent history, missing
  access, or an ambiguous owner and report the affected target. Use CI to
  validate the revision, and authenticate direct pushes through the provider.
