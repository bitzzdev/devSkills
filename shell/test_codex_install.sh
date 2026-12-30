#!/bin/sh
set -eu
root=$(CDPATH= cd -P -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' 0
export HOME="$tmp/user home"
export CODEX_HOME="$tmp/codex home"
project="$tmp/project"
mkdir -p "$project" "$CODEX_HOME"
printf 'Project rules\n' > "$project/AGENTS.md"
printf 'model = "user-model"\n' > "$CODEX_HOME/config.toml"
printf 'Existing global rules\n' > "$CODEX_HOME/AGENTS.md"

(cd "$project" && sh "$root/install.sh")
grep -Fxq 'model = "user-model"' "$CODEX_HOME/config.toml"
grep -Fxq 'Project rules' "$project/AGENTS.md"
test "$(find "$project" -type f -print)" = "$project/AGENTS.md"
cmp "$root/rules/AGENTS.md" "$CODEX_HOME/AGENTS.md"
cmp "$root/hooks/hooks.json" "$CODEX_HOME/hooks.json"
cmp "$root/scripts/gitPostHook.mjs" "$CODEX_HOME/scripts/gitPostHook.mjs"
grep -Fxq 'Existing global rules' "$CODEX_HOME"/AGENTS.md.devskills-backup.*
sh "$root/install.sh" > "$tmp/reinstall"
test ! -s "$tmp/reinstall"

prompt_hook=$(jq -er '.hooks.UserPromptSubmit[0].hooks[0] | select(.type=="command") | .command' "$CODEX_HOME/hooks.json")
git_hook=$(jq -er '.hooks.PostToolUse[0] | select(.matcher=="Bash") | .hooks[0].command' "$CODEX_HOME/hooks.json")
(cd "$project" && sh -c "$prompt_hook") > "$tmp/prompt"
grep -Fxq 'FOLLOW THESE RULES LETTER BY LETTER' "$tmp/prompt"
tail -n +3 "$tmp/prompt" | cmp "$CODEX_HOME/AGENTS.md" -
for command in 'git status' 'cd repo && git commit' '  git diff'; do
    jq -cn --arg command "$command" '{tool_input:{command:$command}}' |
        sh -c "$git_hook" |
        jq -e --arg rules "$CODEX_HOME/AGENTS.md" '.hookSpecificOutput | .hookEventName=="PostToolUse" and (.additionalContext | contains($rules))' >/dev/null
done
printf '%s\n' '{"tool_input":{"command":"cat .gitignore"}}' | sh -c "$git_hook" > "$tmp/non-git"
test ! -s "$tmp/non-git"
printf 'malformed\n' | sh -c "$git_hook" > "$tmp/malformed"
test ! -s "$tmp/malformed"

unset CODEX_HOME
sh "$root/install.sh"
cmp "$root/config/config.toml" "$HOME/.codex/config.toml"
sh -c "$prompt_hook" > "$tmp/default-prompt"
tail -n +3 "$tmp/default-prompt" | cmp "$HOME/.codex/AGENTS.md" -
