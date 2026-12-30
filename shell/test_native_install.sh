#!/bin/sh
set -eu
root=$(CDPATH= cd -P -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' 0
export HOME="$tmp/user home" XDG_CONFIG_HOME="$tmp/user config"
unset CODEX_HOME CLAUDE_CONFIG_DIR PI_CODING_AGENT_DIR COPILOT_HOME GEMINI_CLI_HOME

workspace="$tmp/project path"
sh "$root/install.sh" --dry-run > "$tmp/preview"
test ! -e "$HOME"
mkdir -p "$HOME/.codex/agents" "$XDG_CONFIG_HOME/kilo" "$workspace"
printf 'User rules\n' > "$HOME/.codex/AGENTS.override.md"
printf 'Project rules\n' > "$workspace/AGENTS.md"
cp "$workspace/AGENTS.md" "$tmp/project-rules"
printf '%s\n' '<!-- Managed by devSkills: Dev profile -->' > "$HOME/.codex/agents/dev.toml"
printf '%s\n' 'read: personal.md' > "$HOME/.aider.conf.yml"
printf '%s\n' '{' ' // keep comment' ' "instructions": ["existing.md"],' '}' > "$XDG_CONFIG_HOME/kilo/kilo.jsonc"
printf '%s\n' '{"hooks":{"UserPromptSubmit":[{"hooks":[{"type":"command","command":"echo existing"},{"type":"command","command":"devsk mcp watch"}]}],"PreToolUse":[{"matcher":"Read","hooks":[{"type":"command","command":"echo read"}]}]}}' > "$HOME/.codex/hooks.json"

config="$HOME/.codex/config.toml"
cat > "$config" <<'TOML'
model = "my-model"
developer_instructions = "Keep my \"quoted\" Codex instructions." # user comment
[mcp_servers.devsk]
command = "python3"
args = ["/old/devsk/mcp-server/server.py"]
startup_timeout_sec = 60
[mcp_servers.other]
command = "my-server"
[features]
shell_tool = true
TOML
(cd "$workspace" && sh "$root/install.sh") > "$tmp/install"
cmp "$tmp/project-rules" "$workspace/AGENTS.md"
test "$(find "$workspace" -mindepth 1 -print)" = "$workspace/AGENTS.md"
test ! -e "$HOME/.agents/skills"
test ! -e "$HOME/.codex/agents/dev.toml"
test ! -e "$XDG_CONFIG_HOME/agent-skills/devskills-ci-guard.sh"
grep -Fq '## Human writing' "$config"
grep -Fq 'Keep my \"quoted\" Codex instructions.' "$config"
grep -Fxq '[mcp_servers.other]' "$config"
grep -Fxq 'shell_tool = true' "$config"
if grep -Eq '\[mcp_servers\.devsk\]|Maximum CI/CD testing' "$config"; then exit 1; fi
grep -Fxq 'User rules' "$HOME/.codex/AGENTS.override.md"
grep -Fq 'personal.md' "$HOME/.aider.conf.yml"
grep -Fq 'agent-skills/AGENTS.md' "$HOME/.aider.conf.yml"
grep -Fq 'keep comment' "$XDG_CONFIG_HOME/kilo/kilo.jsonc"
grep -Fq 'existing.md' "$XDG_CONFIG_HOME/kilo/kilo.jsonc"
grep -Fq '/kilo/AGENTS.md' "$XDG_CONFIG_HOME/kilo/kilo.jsonc"
test -s "$XDG_CONFIG_HOME/opencode/plugins/devskills-prompt-rules.js"

hooks="$HOME/.codex/hooks.json"
hook=$(jq -er 'select(.hooks.UserPromptSubmit[0].hooks[0].command == "echo existing") | .hooks.UserPromptSubmit[1].hooks[0].command' "$hooks")
if grep -Fq 'devsk mcp watch' "$hooks"; then exit 1; fi
(cd "$workspace" && sh -c "$hook") > "$tmp/prompt"
grep -Fxq 'FOLLOW THESE RULES' "$tmp/prompt"
grep -Fxq '## Human writing' "$tmp/prompt"
if grep -Eq '^CLI authentication:|Project rules|Maximum CI/CD testing' "$tmp/prompt"; then exit 1; fi
jq -e '.hooks.UserPromptSubmit[0].hooks[0].statusMessage == "DevSkills prompt rules"' "$HOME/.claude/settings.json" > /dev/null
jq -e '.hooks.userPromptTransformed[0].exec == "sh"' "$HOME/.copilot/hooks/devskills-prompt-rules.json" > /dev/null
printf '%s\n' '{"transformedPrompt":"Keep my original prompt"}' |
    sh "$XDG_CONFIG_HOME/agent-skills/devskills-prompt-rules.sh" copilot "$HOME/.copilot/copilot-instructions.md" |
    jq -e '.modifiedTransformedPrompt | startswith("FOLLOW THESE RULES") and endswith("Keep my original prompt")' > /dev/null

sh "$root/install.sh" --agent codex --personal --dry-run > "$tmp/personal-preview"
if grep -Fq 'Maximum CI/CD testing' "$config"; then exit 1; fi
sh "$root/install.sh" --agent codex --personal > "$tmp/personal"
grep -Fq '## Maximum CI/CD testing' "$config"
grep -Fq 'Keep my \"quoted\" Codex instructions.' "$config"
guard=$(jq -er '.hooks.PreToolUse[] | select(.matcher=="Bash") | .hooks[0].command' "$hooks")
guard_status=0
printf '%s\n' '{"tool_name":"Bash","tool_input":{"command":"cd /home/dev/oha && cargo build 2>&1 | grep -E error | head -60"}}' |
    sh -c "$guard" > "$tmp/guard-output" 2> "$tmp/guard-reason" || guard_status=$?
test "$guard_status" -eq 2
grep -Fxq 'FOLLOW THESE RULES' "$tmp/guard-reason"
grep -Fxq '## Maximum CI/CD testing' "$tmp/guard-reason"
for allowed in 'cargo --version' 'gh run watch 42' 'printf "%s" "cargo build"'; do
    jq -cn --arg command "$allowed" '{tool_input:{command:$command}}' | sh -c "$guard"
done
sh "$root/install.sh" --agent codex --personal > "$tmp/reinstall"
if grep -Eq '^(write|retire):' "$tmp/reinstall"; then cat "$tmp/reinstall"; exit 1; fi
sh "$root/install.sh" --agent codex > "$tmp/shared"
if grep -Eq 'Maximum CI/CD testing' "$config"; then exit 1; fi
jq -e '.hooks.PreToolUse == [{"matcher":"Read","hooks":[{"type":"command","command":"echo read"}]}]' "$hooks" > /dev/null
if sh "$root/install.sh" --agent claude --personal > "$tmp/invalid-personal" 2>&1; then exit 1; fi
