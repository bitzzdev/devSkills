# Shell commands for devsk skills

Run `shell/install.sh` from the devSkills checkout, or use `devsk init`.
The shell installer writes the devsk launcher to `~/.local/bin` and adds
the Bash, Zsh, and Fish helpers. Start a new shell after installation.

- `skill -p` runs `devsk update` to refresh the selected checkout from its
  origin and install skills from that local copy.
- `skill -c` uses the same installation path for compatibility.
- `devsk fetch` refreshes only the checkout.

Use `devsk update --dry-run` to preview the refresh.
