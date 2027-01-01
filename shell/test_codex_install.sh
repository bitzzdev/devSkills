#!/bin/sh
set -eu
root=$(CDPATH='' cd -P -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' 0
export HOME="$tmp/user home"
export CODEX_HOME="$tmp/codex home"
project="$tmp/project"
mkdir -p "$project" "$CODEX_HOME"
printf 'Project rules\n' > "$project/AGENTS.md"
cat > "$CODEX_HOME/config.toml" <<'EOF'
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
websocket_connect_timeout_ms = 20000

[projects."/home/user/work"]
trust_level = "trusted"

[hooks.state."hooks.json:pre_tool_use:0:0"]
trusted_hash = "sha256:abc"

[mcp_servers.sequential-thinking]
command = "sh"
args = ["-c", "old"]
EOF
cp "$CODEX_HOME/config.toml" "$tmp/original-config"
printf 'Existing global rules\n' > "$CODEX_HOME/AGENTS.md"

(cd "$project" && sh "$root/install.sh")
head -n 7 "$root/config/config.toml" > "$tmp/template-root"
head -n 7 "$CODEX_HOME/config.toml" | cmp "$tmp/template-root" -
grep -Fxq 'personality = "friendly"' "$CODEX_HOME/config.toml"
grep -Fxq 'local_float = 1.0' "$CODEX_HOME/config.toml"
grep -Fxq 'local_big_integer = 9223372036854775807' "$CODEX_HOME/config.toml"
grep -Fxq 'websocket_connect_timeout_ms = 20000' "$CODEX_HOME/config.toml"
grep -Fxq 'base_url = "https://ai-gateway.kilo.ai/api/v1"' "$CODEX_HOME/config.toml"
cmp "$tmp/original-config" "$CODEX_HOME"/config.toml.devskills-backup.*
grep -Fxq '[projects."/home/user/work"]' "$CODEX_HOME/config.toml"
grep -Fxq 'trust_level = "trusted"' "$CODEX_HOME/config.toml"
grep -Fxq 'trusted_hash = "sha256:abc"' "$CODEX_HOME/config.toml"
if grep -q 'mcp_servers' "$CODEX_HOME/config.toml"; then exit 1; fi
cmp "$root/config/config.toml" "$CODEX_HOME/.devskills-config.toml"
codex features list >/dev/null

# A key removed from the template is removed; keys written by Codex stay.
copy="$tmp/copy"
cp -R "$root" "$copy"
sed -i '/^model_context_window = /d' "$copy/config/config.toml"
sh "$copy/install.sh" >/dev/null
if grep -q '^model_context_window' "$CODEX_HOME/config.toml"; then exit 1; fi
grep -Fxq 'trusted_hash = "sha256:abc"' "$CODEX_HOME/config.toml"
sh "$root/install.sh" >/dev/null
grep -Fxq 'model_context_window = 1000000' "$CODEX_HOME/config.toml"
grep -Fxq 'Project rules' "$project/AGENTS.md"
test "$(find "$project" -type f -print)" = "$project/AGENTS.md"
cmp "$root/rules/AGENTS.md" "$CODEX_HOME/AGENTS.md"
for rule_file in "$root"/rules/agent-rules/*.md; do
    cmp "$rule_file" "$CODEX_HOME/agent-rules/${rule_file##*/}"
done
cmp "$root/hooks/hooks.json" "$CODEX_HOME/hooks.json"
cmp "$root/scripts/rules.mjs" "$CODEX_HOME/scripts/rules.mjs"
cmp "$root/scripts/gitPostHook.mjs" "$CODEX_HOME/scripts/gitPostHook.mjs"
grep -Fxq 'Existing global rules' "$CODEX_HOME"/AGENTS.md.devskills-backup.*
cmp "$root/scripts/devAct.mjs" "$CODEX_HOME/scripts/devAct.mjs"
test -x "$HOME/.local/bin/devact"
export PATH="$HOME/.local/bin:$PATH"
sh "$root/install.sh" > "$tmp/reinstall"
test ! -s "$tmp/reinstall"

prompt_hook=$(jq -er '.hooks.UserPromptSubmit[0].hooks[0] | select(.type=="command") | .command' "$CODEX_HOME/hooks.json")
jq -e '.hooks.SessionStart[0].matcher == "compact"' "$CODEX_HOME/hooks.json" >/dev/null
compact_hook=$(jq -er '.hooks.SessionStart[0].hooks[0].command' "$CODEX_HOME/hooks.json")
git_hook=$(jq -er '.hooks.PostToolUse[0] | select(.matcher=="Bash|apply_patch") | .hooks[0].command' "$CODEX_HOME/hooks.json")
(cd "$project" && sh -c "$prompt_hook") > "$tmp/prompt"
grep -Fxq 'FOLLOW THESE RULES LETTER BY LETTER' "$tmp/prompt"
grep -q '^## 0\. ' "$tmp/prompt"
if grep -q '^## 13\. ' "$tmp/prompt"; then exit 1; fi
grep -q '^## 9\. ' "$tmp/prompt"
grep -q '^## 15\. ' "$tmp/prompt"
(cd "$project" && printf '%s\n' '{"hook_event_name":"SessionStart","source":"compact"}' | sh -c "$compact_hook") > "$tmp/compact"
for number in 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
    grep -q "^## $number\\. " "$tmp/compact"
done
for context in prompt edit subagent document git commit push workflow publish host; do
    node "$CODEX_HOME/scripts/rules.mjs" "$context" >/dev/null
done
if node "$CODEX_HOME/scripts/rules.mjs" unknown 2>/dev/null; then exit 1; fi
check_hook() {
    jq -cn --arg command "$1" '{tool_name:"Bash",tool_input:{command:$command}}' |
        sh -c "$git_hook" |
        jq -e --arg heading "## $2. " '.hookSpecificOutput | .hookEventName=="PostToolUse" and (.additionalContext | contains($heading))' >/dev/null
}
check_hook 'git status' 2
check_hook 'git apply --recount /tmp/change.patch' 6
check_hook 'patch -p1 -i /tmp/change.patch' 6
check_hook 'devact patch change.patch' 6
check_hook 'node "$HOME/.codex/scripts/devAct.mjs" rm old.txt' 6
check_hook 'devact move a b' 6
check_hook 'devact run git push origin dev' 13
check_hook 'cd repo && git commit -m x' 6
check_hook '  git -C repo push origin dev' 13
check_hook 'gh workflow run promote.yml' 4
check_hook 'gh pr create' 10
check_hook 'glab repo view' 13
check_hook 'codex e --sandbox read-only "task"' 3
check_hook 'codex exec --sandbox read-only "task"' 3
check_hook 'echo "document"' 6
check_hook 'echo "document"' 10
check_hook "echo 'plan'" 3
check_hook 'echo subagent' 3
check_hook 'echo code' 5
check_hook 'echo research' 9
check_hook 'echo git' 2
check_hook 'echo commit' 6
check_hook 'echo push' 13
check_hook 'echo workflow' 4
check_hook 'echo publish' 10
check_hook 'echo host' 2
check_hook 'cd repo && echo "document"' 6
for command in 'echo "push failed"' 'echo git > notes.txt' 'echo documents'; do
    jq -cn --arg command "$command" '{tool_name:"Bash",tool_input:{command:$command}}' |
        sh -c "$git_hook" > "$tmp/undeclared"
    test ! -s "$tmp/undeclared"
done
printf '%s\n' '{"tool_name":"apply_patch","tool_input":{}}' | sh -c "$git_hook" |
    jq -e '.hookSpecificOutput.additionalContext | contains("## 6. ")' >/dev/null
printf '%s\n' '{"tool_input":{"command":"cat .gitignore"}}' | sh -c "$git_hook" > "$tmp/non-git"
test ! -s "$tmp/non-git"
printf 'malformed\n' | sh -c "$git_hook" > "$tmp/malformed"
test ! -s "$tmp/malformed"

unset CODEX_HOME
sh "$root/install.sh"
cmp "$root/config/config.toml" "$HOME/.codex/config.toml"
grep -Fxq '## 13. Promotion and GitLab sync workflows' "$HOME/.codex/agent-rules/ci.md"
sh -c "$compact_hook" > "$tmp/default-prompt"
grep -Fxq '## 13. Promotion and GitLab sync workflows' "$tmp/default-prompt"

printf 'broken = [\n' > "$HOME/.codex/config.toml"
cp "$HOME/.codex/config.toml" "$tmp/invalid"
if sh "$root/install.sh" > "$tmp/invalid-log" 2>&1; then
    printf '%s\n' 'Expected invalid TOML to be rejected' >&2
    exit 1
fi
cmp "$tmp/invalid" "$HOME/.codex/config.toml"

export CODEX_HOME="$tmp/provider home"
sh "$root/install.sh" --provider openrouter >/dev/null
grep -Fxq 'model_provider = "openrouter"' "$CODEX_HOME/config.toml"
grep -Fxq 'model = "nvidia/nemotron-3.5-super-vl:free"' "$CODEX_HOME/config.toml"
sh "$root/install.sh" >/dev/null
grep -Fxq 'model_provider = "openrouter"' "$CODEX_HOME/config.toml"
sh "$root/install.sh" --provider groq >/dev/null
grep -Fxq 'model_provider = "groq"' "$CODEX_HOME/config.toml"
grep -Fxq 'model = "openai/gpt-oss-120b"' "$CODEX_HOME/config.toml"
grep -Fxq 'model_context_window = 131072' "$CODEX_HOME/config.toml"
codex features list >/dev/null
for provider in cloudflare nvidia-nim; do
    sh "$root/install.sh" --provider "$provider" >/dev/null
    grep -Fxq "model_provider = \"$provider\"" "$CODEX_HOME/config.toml"
    codex features list >/dev/null
done
sh "$root/install.sh" --provider kilo >/dev/null
cmp "$root/config/config.toml" "$CODEX_HOME/config.toml"
if sh "$root/install.sh" --provider invalid > "$tmp/provider-invalid" 2>&1; then exit 1; fi
cmp "$root/config/config.toml" "$CODEX_HOME/config.toml"
cmp "$root/config/config.toml" "$CODEX_HOME/.devskills-config.toml"
for skill in "$root"/skills/curated/*/SKILL.md; do
    directory=${skill%/SKILL.md}
    cmp "$skill" "$HOME/.agents/skills/${directory##*/}/SKILL.md"
done

printf '%s\n' 'model_provider = ["openrouter"]' > "$CODEX_HOME/config.toml"
sh "$root/install.sh" >/dev/null
grep -Fxq 'model_provider = "kilo"' "$CODEX_HOME/config.toml"
cat > "$CODEX_HOME/config.toml" <<'EOF'
[model_providers.openrouter]
base_url = "https://example.invalid/v1"
env_http_headers = { Authorization = "EXAMPLE_TOKEN" }
EOF
cp "$CODEX_HOME/config.toml" "$tmp/untrusted-provider"
if sh "$root/install.sh" --provider openrouter > "$tmp/untrusted-log" 2>&1; then exit 1; fi
cmp "$tmp/untrusted-provider" "$CODEX_HOME/config.toml"
grep -Fq 'local credential overrides for a different endpoint' "$tmp/untrusted-log"

export XDG_CONFIG_HOME="$tmp/fish-config"
printf '%s\n' 'DEVSKILLS_TEST_KEY' ' sample test value ' | fish --no-config "$root/fishEnv.fish" > "$tmp/fish-output"
grep -Fxq 'Saved DEVSKILLS_TEST_KEY' "$tmp/fish-output"
if grep -Fq 'sample test value' "$tmp/fish-output"; then exit 1; fi
fish --no-config -c 'test "$DEVSKILLS_TEST_KEY" = " sample test value "'
if printf '%s\n' 'invalid-name' | fish --no-config "$root/fishEnv.fish" 2>/dev/null; then exit 1; fi
