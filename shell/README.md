# Smart skills sync for every shell

These helpers synchronize installed copies of `bitzzdev/devSkills` from
GitHub. Set `SKILLS_GITLAB_URL` only for an intentionally configured
alternate read source.

## Install

From the skills repository:

```bash
shell/install.sh
```

The installer copies the sync script and shell helpers into
`${XDG_DATA_HOME:-$HOME/.local/share}/agent-skills/`, installs the fish
functions into `~/.config/fish/functions/`, and adds a managed source block to
`~/.bashrc` and `~/.zshrc`.

Options:

```bash
shell/install.sh --dry-run
shell/install.sh --no-fish
shell/install.sh --no-rc
```

## Commands

Fish:

```fish
skill -p
pull_agent_skills
update_agent_skill_repo ~/.agents/skills
skill -c
```

Bash and zsh:

```bash
skill -p
pull_agent_skills
skill-pull
skill -c
```

`skill -p` and `pull_agent_skills` sync every known skills folder. `skill -c`
and `clone_agent_skills` clone missing folders from GitHub and add the GitLab
remote.

## CI verification

GitHub CI is checked with the `gh` CLI. GitLab CI is checked with the GitLab
API when a token is available:

```bash
export GITLAB_TOKEN=your_read_api_token
```

Without a token, the sync still updates from the newest dev commit, but reports
GitLab CI as unverified. After you confirm a GitLab dev pipeline passed in the
web UI, you can trust it locally:

```bash
mkdir -p ~/.config/agent-skills
touch ~/.config/agent-skills/trust-gitlab-dev
```

Remove that marker when you want the script to require a token again.

## Branch switching

The sync will switch a clone between `main` and `dev` only when:

- The working tree is clean.
- The selected branch has passing CI evidence.
- The clone is behind the selected commit.

It never resets or discards local commits. A dirty clone or a diverged branch is
reported and skipped.

## Paths

- Sync script: `scripts/sync_skills.py`
- Fish functions: `shell/fish/functions/`
- Shared shell helpers: `shell/shared/agent-skills.sh`
- Bash entry point: `shell/bash/agent-skills.sh`
- Zsh entry point: `shell/zsh/agent-skills.zsh`
- Installed data: `${XDG_DATA_HOME:-$HOME/.local/share}/agent-skills/`
