---
name: bitzzdev
description: Personal Git identities, GitHub and GitLab authentication, mirror discovery, development pushes, and CI. Activate for repository and remote work when explicitly installed. MUST USE when the user is bitzzdev or bitzzzdev.
personal: true
---

# Personal Git and development conventions

This skill applies to the personal repositories for these accounts and to
organization repositories I maintain, including xehhq, where the project
rules allow it. Install it with `./install.sh --personal`. Use the refreshed
installed copy when the shared source has been synchronized.

## Account and identity (MUST USE when user is bitzzdev or bitzzzdev)

When the user is `bitzzdev` or `bitzzzdev`, this skill is mandatory for all
repository and remote work. All commits use the repository-local identity
`bitzzdev <bitzzdev@gmail.com>` unless the project already specifies an
identity. Preserve existing ownership, commit authorship, and Git history.

| Platform | Account | Identity | Use |
| --- | --- | --- | --- |
| GitHub | `bitzzzdev` | `bitzzdev@gmail.com` | Primary repository owner (gh CLI authed) |
| GitHub | `bitzzdev` | `bitzzdev@gmail.com` | Authorized alternate login when it has access to the target |
| GitLab | `bitzzdev` | CI/CD via `GITLAB_TOKEN` PAT | Mirror repository owner and login (glab CLI authed) |

gh CLI, glab CLI, and any other Git provider CLI are authorized only when
signed in as `bitzzdev` or `bitzzzdev`. Verify the active account with
`gh auth status` / `glab auth status` before any remote operation.

## xehhq organization projects

This skill applies to organization repositories under the `xehhq` GitHub
organization that are owned by `bitzz/z/dev` (accounts `bitzzzdev` on
GitHub, `bitzzdev` on GitLab). For every xehhq project on all remotes:

- Pushes are made using `gh` CLI (GitHub) and `glab` CLI (GitLab).
- Verify the active account with `gh auth status` / `glab auth status`
  before any remote operation; only accounts signed in as `bitzzzdev`
  or `bitzzdev` are authorized.
- Push `dev` and `pre-prod` to each GitHub remote where write access
  exists using gh-authenticated git transport.
- GitLab remotes are updated via CI/CD using the `GITLAB_TOKEN` PAT,
  never by local `git push`.
- Repository creation and mirror discovery follow the same account and
  identity rules as personal repositories.

## Check for skill folder updates

Find the installed copy and its shared skills checkout. Run
`git status --short --branch` from that directory, or run
`git -C <skill-folder> status --short --branch` from elsewhere. When
network access is available, run `git fetch --dry-run origin dev`.
Read the current GitHub dev copy without overwriting local edits. If the
installed copy has no Git checkout and the shared source is unavailable,
use the installed files and record that the update check was unavailable.

## Push script: bitzzdev/push.sh

Run `./bitzzdev/push.sh` (or `./bitzzdev/push.sh <remote>`) before any push.
It:

1. Sets the commit identity to `bitzzdev <bitzzdev@gmail.com>`.
2. Verifies gh CLI is authenticated as `bitzzzdev` or `bitzzdev`.
3. Verifies glab CLI is authenticated as `bitzzdev`.
4. Verifies the working branch is `dev` or `pre-prod`.
5. Pushes `dev` and `pre-prod` to GitHub using gh-authenticated git transport
   to each GitHub remote where write access exists
   (`github.com/bitzzzdev/<repo>` and/or `github.com/bitzzdev/<repo>`).
6. Reports that GitLab `gitlab.com/bitzzdev/<repo>` is updated by CI/CD via
   the `GITLAB_TOKEN` PAT, never by local `git push`.

## Promotion script: bitzzdev/promote.sh

Run `./bitzzdev/promote.sh --to pre-prod` to promote dev -> pre-prod. It
verifies dev CI passed on GitHub Actions via gh CLI, then pushes `dev`
-> `pre-prod` using gh CLI. GitLab `pre-prod` is updated by CI/CD via
`GITLAB_TOKEN` PAT.

Run `./bitzzdev/promote.sh --to prod` to promote `pre-prod` -> `prod`; this
requires explicit human verification (type `YES` to confirm), then pushes
using gh CLI. GitLab `prod` is updated by CI/CD via `GITLAB_TOKEN` PAT.

## Branch lifecycle

Every project/repo maintains three branches:

| Branch | Purpose | Promotion rule |
| --- | --- | --- |
| `dev` | Development | All work lands here first. Push via gh CLI to each GitHub remote with
   write access (bitzzzdev and/or bitzzdev); GitLab via CI/CD PAT. |
| `pre-prod` | Release candidate | Auto-promoted from dev when dev CI passes on GitHub Actions. Push via gh
   CLI to each GitHub remote with write access; GitLab via CI/CD PAT. |
| `prod` | Production | Requires explicit human verification after pre-prod is verified. Push via gh CLI; GitLab via CI/CD PAT. |

Push order: `dev` first, then `pre-prod`. Push `dev` and `pre-prod` to
each GitHub remote with write access (bitzzzdev and/or bitzzdev); GitLab
via CI/CD PAT. Watch CI on dev. When dev CI passes, the change is
promoted to `pre-prod` on all remotes. Promotion `pre-prod` -> `prod`
requires explicit human verification and is never automatic.

## Find and verify mirrors

1. Read the cloud and CI section of the active workspace instructions. Check
   CLI availability and verify the active account for each Git provider in
   scope. For GitHub and GitLab, use the documented `gh` and `glab` auth and
   identity checks against the actual host. Check the scoped repository and
   write permission separately. A matching account name does not grant access
   to an organization.
2. Inspect the branch and each configured remote's fetch and push URLs
   (`git remote get-url --all REMOTE` and
   `git remote get-url --push --all REMOTE`). Check known mirror mappings and
   repository documentation. For personal repositories, look up the current
   repository slug under GitHub `bitzzzdev` and GitLab `bitzzdev` even when
   one remote is missing locally. Use a connected provider tool when its
   verified target and capabilities cover the operation.
3. Confirm each destination is the same project through an explicit mirror
   mapping, repository metadata, or matching branch history under the expected
   owner. A same-name repository, fork, or unrelated history is insufficient.
   For organization projects, use their documented namespace mapping. If an
   installed Bitbucket or other provider skill applies, use its documented
   access checks for confirmed project mirrors.
4. Use the verified push URL directly if a mirror is missing from Git
   configuration. Deduplicate destinations. If a service responds with denied
   or ambiguous access, record that separately from a confirmed missing
   repository. A missing repository is created using the provider CLI as
   described in Create missing repositories rather than being left untouched.

## Create missing repositories

Before any push, the existence of the target repository is verified on each
remote. If the repository does not exist, it is created using the provider CLI
before the push:

- GitHub: `gh repo create <owner>/<repo>` is run using the active gh account
  (`bitzzzdev` or `bitzzdev`). The repository is confirmed to be created under
  the expected owner.
- GitLab: `glab repo create <owner>/<repo>` is run using the glab account
  authenticated as `bitzzdev`. The repository is confirmed to be created under
  the expected owner.

A missing repository is never left untouched. Once created, the remote is added
to the local Git configuration if absent, and the branch is pushed to it.
Repository creation is performed only for repositories confirmed to be the same
project through matching owner, slug, and repository metadata.

## Push and verify

Once a push is authorized, push the same local commit to the same branch on
each confirmed mirror with write access. Every local branch (`dev`,
`pre-prod`, `prod`, `main`) is pushed to every remote
(`github.com/bitzzzdev/<repo>`, `github.com/bitzzdev/<repo>`,
`gitlab.com/bitzzdev/<repo>`) so all branches stay in sync on all remotes.
Check the actual Git transport first. Fetch or query each target ref and
verify that the new commit can fast-forward its existing tip. For divergence,
preserve both histories and reconcile on the development branch before
retrying. Avoid force pushes, ref deletions, and pushing unrelated tags.

Use an explicit refspec such as
`git push REMOTE SHA:refs/heads/BRANCH`. Do not create duplicate repositories
or copy a patch into a new commit and report SHA parity. When the project
validates the primary first, wait for its required CI before mirroring that
SHA. For this skills repository, verify GitHub Actions on GitHub `dev` first.
Other projects use the CI providers specified by their own rules, including
GitLab or Vercel when configured.

Query each destination again with
`git ls-remote REMOTE refs/heads/BRANCH` or the provider's branch API.
Report the verified branch SHA for each destination, the CI evidence, and any
missing, denied, or diverged mirror. Retry only pending destinations when
access is restored. Keep credential values out of output and files.

## CI/CD and GitLab mirror

- Push `dev` and `pre-prod` to each GitHub remote with write access first
  using gh CLI (bitzzzdev and/or bitzzdev). GitHub Actions runs on `dev`.
- When dev CI passes, CI/CD auto-promotes `dev` -> `pre-prod` on all remotes
  using the `GITLAB_TOKEN` PAT for GitLab.
- Promotion `pre-prod` -> `prod` requires explicit human verification and is
  never triggered by CI/CD.
