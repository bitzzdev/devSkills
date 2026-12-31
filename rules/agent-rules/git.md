# Git and repositories

## 2. Repositories and Git safety

- Counterparts on both hosts must be confirmed: `bitzzdev/<repo>` maps to `bitzzdev/<repo>`, `xehhq/<repo>` to `xehhq/<repo>`.
- Authenticated `gh` and `glab` must be used with the accounts below, and write access verified.
- Changes are pushed to GitHub, and CI syncs them to GitLab (section 13).
- `dev`, `pre-prod` and `prod` must exist on every remote. Missing branches are created before a push.
- History and existing branches must be preserved. Shared history is never rewritten, and force-pushes are forbidden.
- Diverged remote branches are fetched and integrated by fast-forward or merge. Source trees must be verified as matching, and only forward-moving revisions pushed.

### Accounts and push target

`bitzzdev` (two z's) and `xehhq` are each a GitHub organization and a GitLab group. Neither is used as a login. `bitzzzdev` (three z's) is a personal account.

| Host | Accounts to sign in with | Repositories are pushed to |
| --- | --- | --- |
| GitHub | `bitzzzdev` (default), `devlovescs` | `bitzzdev/<repo>` or `xehhq/<repo>` |
| GitLab | `bitzzzdev` | `bitzzdev/<repo>` or `xehhq/<repo>` |

- A repository stays with its owner on both hosts: `bitzzdev` to `bitzzdev`, `xehhq` to `xehhq`. It is never copied from one to the other.
- Nothing is pushed to, and no repository or fork is created under, a personal account. New repositories are created under `bitzzdev`, unless the user names `xehhq`.
- Before a push, the remote URL is checked with `git remote get-url --push`, and the active login with `gh auth status` or `glab auth status`.
- `devlovescs` is used only when `bitzzzdev` lacks access or cannot sign in, or when the user names it. The account that was used is reported.
- A second account is never used to get around branch protection, a required review or production approval.
- The account is selected per command, so that the global login is not switched:

  ```bash
  token=$(gh auth token --hostname github.com --user bitzzzdev) || exit 1
  GH_TOKEN="$token" git -c credential.helper= -c 'credential.helper=!gh auth git-credential' push origin <sha>:dev
  ```

- Tokens are never printed, committed or stored in a remote URL.
- The Git author name and email are not changed without approval.
- If neither account has access, or a login is missing, work stops and the user is asked to run `gh auth login` or `glab auth login`.
