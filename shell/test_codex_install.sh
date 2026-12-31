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
cat > "$CODEX_HOME/config.toml" <<'TOMLEOF'
# Existing settings are recoverable from the backup.

approval_policy = "on-request"
personality = "friendly"
local_float = 1.0
local_big_integer = 9223372036854775807

model = "user-model"
additional_developer_instructions = "old local instructions"
model_instructions_file = "old.md"

[model_providers.kilo]
name = "Old Kilo"
base_url = "https://example.com/api/v1"
request_max_retries = 2

[mcp_servers.local-service]
command = "node"
args = ["local-service.js"]
TOMLEOF
cp "$CODEX_HOME/config.toml" "$tmp/original-config"
printf 'Existing global rules\n' > "$CODEX_HOME/AGENTS.md"

(cd "$project" && sh "$root/install.sh")
head -n 12 "$root/config/config.toml" > "$tmp/template-root"
head -n 12 "$CODEX_HOME/config.toml" | cmp "$tmp/template-root" -
grep -Fxq 'personality = "friendly"' "$CODEX_HOME/config.toml"
grep -Fxq 'local_float = 1.0' "$CODEX_HOME/config.toml"
grep -Fxq 'local_big_integer = 9223372036854775807' "$CODEX_HOME/config.toml"
grep -Fxq 'request_max_retries = 2' "$CODEX_HOME/config.toml"
grep -Fxq 'base_url = "https://ai-gateway.kilo.ai/api/v1"' "$CODEX_HOME/config.toml"
cmp "$tmp/original-config" "$CODEX_HOME"/config.toml.devskills-backup.*
(cd "$project" && codex mcp get sequential-thinking --json) > "$tmp/sequential-thinking.json"
node "$root/shell/test_sequential_thinking.mjs" "$tmp/sequential-thinking.json"
(cd "$project" && codex mcp get local-service --json) |
    jq -e '.transport | .command == "node" and .args == ["local-service.js"]' >/dev/null
grep -Fxq 'Project rules' "$project/AGENTS.md"
test "$(find "$project" -type f -print)" = "$project/AGENTS.md"
cmp "$root/rules/AGENTS.md" "$CODEX_HOME/AGENTS.md"
cmp "$root/hooks/hooks.json" "$CODEX_HOME/hooks.json"
cmp "$root/scripts/gitPostHook.mjs" "$CODEX_HOME/scripts/gitPostHook.mjs"
cmp "$root/scripts/injectRules.mjs" "$CODEX_HOME/scripts/injectRules.mjs"
cmp "$root/scripts/sequentialThinking.mjs" "$CODEX_HOME/scripts/sequentialThinking.mjs"
cmp "$root/config/quiet.config.toml" "$CODEX_HOME/quiet.config.toml"
grep -Fxq 'Existing global rules' "$CODEX_HOME"/AGENTS.md.devskills-backup.*
sh "$root/install.sh" > "$tmp/reinstall"
test ! -s "$tmp/reinstall"

prompt_hook=$(jq -er '.hooks.UserPromptSubmit[0].hooks[0] | select(.type=="command") | .command' "$CODEX_HOME/hooks.json")
jq -e '.hooks | .SessionStart == [(.UserPromptSubmit[0] + {matcher: "compact"})]' "$CODEX_HOME/hooks.json" >/dev/null
compact_hook=$(jq -er '.hooks.SessionStart[0].hooks[0].command' "$CODEX_HOME/hooks.json")
jq -e '.hooks.UserPromptSubmit[0].hooks[1] |
    .type == "mcp_tool" and .server == "sequential-thinking" and .tool == "sequentialthinking" and
    .input.thoughtNumber == 1 and .input.totalThoughts == 1 and .input.nextThoughtNeeded == false' "$CODEX_HOME/hooks.json" >/dev/null
git_hook=$(jq -er '.hooks.PostToolUse[0] | select(.matcher=="Bash") | .hooks[0].command' "$CODEX_HOME/hooks.json")
(cd "$project" && sh -c "$prompt_hook") > "$tmp/prompt"
grep -Fxq 'FOLLOW THESE RULES LETTER BY LETTER' "$tmp/prompt"
tail -n +3 "$tmp/prompt" | cmp "$CODEX_HOME/AGENTS.md" -
(cd "$project" && printf '%s\n' '{"hook_event_name":"SessionStart","source":"compact"}' | sh -c "$compact_hook") > "$tmp/compact"
cmp "$tmp/prompt" "$tmp/compact"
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
cmp "$root/config/quiet.config.toml" "$HOME/.codex/quiet.config.toml"
grep -Fxq '## 13. Promotion and GitLab sync workflows' "$HOME/.codex/AGENTS.md"
sh -c "$prompt_hook" > "$tmp/default-prompt"
tail -n +3 "$tmp/default-prompt" | cmp "$HOME/.codex/AGENTS.md" -

printf 'broken = [\n' > "$HOME/.codex/config.toml"
cp "$HOME/.codex/config.toml" "$tmp/invalid"
if sh "$root/install.sh" > "$tmp/invalid-log" 2>&1; then
    printf '%s\n' 'Expected invalid TOML to be rejected' >&2
    exit 1
fi
cmp "$tmp/invalid" "$HOME/.codex/config.toml"
