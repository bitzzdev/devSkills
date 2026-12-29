#!/bin/sh
set -eu
root=$(CDPATH= cd -P -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' 0
export HOME="$tmp/user home" XDG_CONFIG_HOME="$tmp/user config"
unset CODEX_HOME CLAUDE_CONFIG_DIR PI_CODING_AGENT_DIR COPILOT_HOME GEMINI_CLI_HOME DEVSK_BIN_DIR
workspace="$tmp/project path"
sh "$root/install.sh" --workspace "$workspace" --dry-run > "$tmp/preview"
test ! -e "$HOME"
test ! -e "$workspace"
mkdir -p "$HOME/.codex" "$XDG_CONFIG_HOME/kilo" "$workspace"
printf 'User rules\n' > "$HOME/.codex/AGENTS.override.md"
printf 'Project rules\n' > "$workspace/AGENTS.md"
printf '%s\n' 'model: chosen' 'read:' '  - personal.md' > "$HOME/.aider.conf.yml"
printf '%s\n' '{' ' // keep comment' ' "instructions": ["existing.md"],' '}' > "$XDG_CONFIG_HOME/kilo/kilo.jsonc"
sh "$root/install.sh" --workspace "$workspace" > "$tmp/install"
grep -Fxq 'User rules' "$HOME/.codex/AGENTS.override.md"
grep -Fxq '## Debugging' "$HOME/.codex/AGENTS.override.md"
grep -Fxq '## Bitzzdev organization workflow' "$HOME/.codex/AGENTS.override.md"
grep -Fxq 'Project rules' "$workspace/AGENTS.md"
grep -Fxq 'alwaysApply: true' "$workspace/.cursor/rules/devskills.mdc"
grep -Fxq 'inclusion: always' "$workspace/.kiro/steering/devskills.md"
grep -Fq 'personal.md' "$HOME/.aider.conf.yml"
grep -Fq 'agent-skills/AGENTS.md' "$HOME/.aider.conf.yml"
grep -Fq 'keep comment' "$XDG_CONFIG_HOME/kilo/kilo.jsonc"
grep -Fq 'existing.md' "$XDG_CONFIG_HOME/kilo/kilo.jsonc"
grep -Fq '/kilo/AGENTS.md' "$XDG_CONFIG_HOME/kilo/kilo.jsonc"
for folder in .agents .claude .cursor .gemini .kiro; do
    test -f "$HOME/$folder/skills/seo/SKILL.md"
    test ! -e "$HOME/$folder/skills/errorDocs"
done
sh "$root/install.sh" --workspace "$workspace" > "$tmp/reinstall"
if grep -q '^write:' "$tmp/reinstall"; then cat "$tmp/reinstall"; exit 1; fi
sh "$root/install.sh" --list-workspaces | grep -Fxq "$workspace"
sh "$root/install.sh" --forget-workspace "$workspace"
test -f "$workspace/AGENTS.md"
printf '%s\n' 'Local SEO edit' > "$HOME/.agents/skills/seo/SKILL.md"
sh "$root/install.sh" --agent codex --no-personal --global-only
grep -Fxq 'Local SEO edit' "$HOME/.agents/skills/seo/SKILL.md"
if grep -q 'Bitzzdev organization workflow' "$HOME/.codex/AGENTS.override.md"; then exit 1; fi
mkdir -p "$HOME/.local/bin"
printf '%s\n' '#!/bin/sh' '# Managed by devsk' > "$HOME/.local/bin/devsk"
sh "$root/install.sh" --agent codex --global-only --retire-legacy
test ! -e "$HOME/.local/bin/devsk"
