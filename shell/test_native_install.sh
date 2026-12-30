#!/bin/sh
set -eu
root=$(CDPATH= cd -P -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' 0
export HOME="$tmp/user home" XDG_CONFIG_HOME="$tmp/user config"
unset CODEX_HOME CLAUDE_CONFIG_DIR PI_CODING_AGENT_DIR COPILOT_HOME GEMINI_CLI_HOME DEVSK_BIN_DIR
workspace="$tmp/project path"
sh "$root/install.sh" --dry-run > "$tmp/preview"
test ! -e "$HOME"
test ! -e "$workspace"
mkdir -p "$HOME/.codex" "$XDG_CONFIG_HOME/kilo" "$XDG_CONFIG_HOME/agent-skills" "$workspace"
printf 'User rules\n' > "$HOME/.codex/AGENTS.override.md"
codex_config=$HOME/.codex/config.toml
cat > "$codex_config" <<'TOML'
model = "my-model"
developer_instructions = "Keep my \"quoted\" Codex instructions." # user comment
[features]
shell_tool = true
TOML
printf 'Project rules\n' > "$workspace/AGENTS.md"
cp "$workspace/AGENTS.md" "$tmp/project-rules"
printf '%s\n' "$workspace" > "$XDG_CONFIG_HOME/agent-skills/workspaces"
printf '%s\n' 'model: chosen' 'read:' '  - personal.md' > "$HOME/.aider.conf.yml"
printf '%s\n' '{' ' // keep comment' ' "instructions": ["existing.md"],' '}' > "$XDG_CONFIG_HOME/kilo/kilo.jsonc"
printf '%s\n' '{"other":true,"hooks":{"UserPromptSubmit":[{"hooks":[{"type":"command","command":"echo existing"}]}]}}' > "$HOME/.codex/hooks.json"
(cd "$workspace" && sh "$root/install.sh") > "$tmp/install"
grep -Fxq 'User rules' "$HOME/.codex/AGENTS.override.md"
grep -Fxq '## Debugging' "$HOME/.codex/AGENTS.override.md"
grep -Fxq '## Commits, progress, and issues' "$HOME/.codex/AGENTS.override.md"
grep -Fxq '## Architecture and stack research' "$HOME/.codex/AGENTS.override.md"
grep -Fxq '## Production readiness' "$HOME/.codex/AGENTS.override.md"
grep -Fxq '## CLI authentication, CI, and deployments' "$HOME/.codex/AGENTS.override.md"
grep -Fq '## Human writing' "$codex_config"
grep -Fq 'Keep my \"quoted\" Codex instructions.' "$codex_config"
grep -Fxq '[features]' "$codex_config"
grep -Fxq 'shell_tool = true' "$codex_config"
if grep -Fq '## Maximum CI/CD testing' "$codex_config"; then exit 1; fi
if grep -Fq 'Bitzzdev repository workflow' "$HOME/.codex/AGENTS.override.md"; then exit 1; fi
grep -Fxq '## Maximum CI/CD testing' "$XDG_CONFIG_HOME/agent-skills/bitzzdev.md"
for profile in "$HOME/.codex/agents/dev.toml" "$HOME/.claude/agents/dev.md" \
    "$XDG_CONFIG_HOME/opencode/agents/dev.md" "$XDG_CONFIG_HOME/kilo/agent/dev.md" \
    "$HOME/.pi/agent/prompts/dev.md" "$HOME/.gemini/agents/dev.md" \
    "$HOME/.kiro/agents/dev.md" "$HOME/.copilot/agents/dev.agent.md" \
    "$HOME/.cursor/agents/dev.md" "$HOME/.codeium/windsurf/global_workflows/dev.md" \
    "$HOME/.gemini/config/agents/dev.md" "$XDG_CONFIG_HOME/agent-skills/dev.md"; do
    grep -Fxq '## Architecture and stack research' "$profile"
    grep -Fxq '## Maximum CI/CD testing' "$profile"
done
grep -Fxq 'name = "Dev"' "$HOME/.codex/agents/dev.toml"
grep -Fxq "'''" "$HOME/.codex/agents/dev.toml"
cmp "$tmp/project-rules" "$workspace/AGENTS.md"
test "$(find "$workspace" -mindepth 1 -print)" = "$workspace/AGENTS.md"
grep -Fxq "$workspace" "$XDG_CONFIG_HOME/agent-skills/workspaces"
grep -Fxq 'inclusion: always' "$HOME/.kiro/steering/devskills.md"
grep -Fq 'personal.md' "$HOME/.aider.conf.yml"
grep -Fq 'agent-skills/AGENTS.md' "$HOME/.aider.conf.yml"
grep -Fq 'keep comment' "$XDG_CONFIG_HOME/kilo/kilo.jsonc"
grep -Fq 'existing.md' "$XDG_CONFIG_HOME/kilo/kilo.jsonc"
grep -Fq '/kilo/AGENTS.md' "$XDG_CONFIG_HOME/kilo/kilo.jsonc"
if command -v jq >/dev/null 2>&1; then
    mkdir "$tmp/bin"
    cat > "$tmp/bin/gh" <<'STUB'
#!/bin/sh
test "$*" = 'auth status --hostname github.com' || exit 2
printf '%s\n' '✓ Logged in to github.com account bitzzzdev (keyring)' '  - Active account: false' >&2
printf '✓ Logged in to github.com account %s (keyring)\n' "$TEST_GH_USER" >&2
printf '%s\n' '  - Active account: true' '  - Token: secret-test-value' >&2
STUB
    cat > "$tmp/bin/glab" <<'STUB'
#!/bin/sh
test "$*" = 'auth status --hostname gitlab.com' || exit 2
printf '✓ Logged in to gitlab.com as %s (keyring)\n' "$TEST_GLAB_USER" >&2
STUB
    chmod +x "$tmp/bin/gh" "$tmp/bin/glab"
    export PATH="$tmp/bin:$PATH" TEST_GH_USER=someone-else TEST_GLAB_USER=someone-else
    hook=$(jq -er 'select(.other and .hooks.UserPromptSubmit[0].hooks[0].command == "echo existing") | .hooks.UserPromptSubmit[1].hooks[0].command' "$HOME/.codex/hooks.json")
    (cd "$workspace" && sh -c "$hook") > "$tmp/codex-hook"
    grep -Fxq 'FOLLOW THESE RULES' "$tmp/codex-hook"
    grep -Fxq 'User rules' "$tmp/codex-hook"
    grep -Fxq '## Human writing' "$tmp/codex-hook"
    if grep -Eq 'Project rules|Maximum CI/CD testing|secret-test-value' "$tmp/codex-hook"; then exit 1; fi
    (cd "$workspace" && TEST_GH_USER=bitzzzdev sh -c "$hook") > "$tmp/codex-hook"
    grep -Fxq 'CLI authentication: gh=bitzzzdev, glab=someone-else.' "$tmp/codex-hook"
    grep -Fxq '## Maximum CI/CD testing' "$tmp/codex-hook"
    printf '%s\n' '{"transformedPrompt":"Keep my original prompt"}' |
        (cd "$workspace" && TEST_GLAB_USER=devlovescs sh "$XDG_CONFIG_HOME/agent-skills/devskills-prompt-rules.sh" copilot "$HOME/.copilot/copilot-instructions.md") |
        jq -e '.modifiedTransformedPrompt | startswith("FOLLOW THESE RULES") and contains("## Human writing") and contains("## Maximum CI/CD testing") and endswith("Keep my original prompt") and (contains("Project rules") | not)' > /dev/null
    jq -e '.hooks.UserPromptSubmit[0].hooks[0].statusMessage == "DevSkills prompt rules"' "$HOME/.claude/settings.json" > /dev/null
    jq -e '.hooks.userPromptTransformed[0].exec == "sh"' "$HOME/.copilot/hooks/devskills-prompt-rules.json" > /dev/null
fi
test -s "$XDG_CONFIG_HOME/opencode/plugins/devskills-prompt-rules.js"
for folder in "$HOME/.agents/skills" "$HOME/.claude/skills" "$HOME/.cursor/skills" \
    "$HOME/.gemini/skills" "$HOME/.kiro/skills" "$HOME/.copilot/skills" \
    "$HOME/.pi/agent/skills" "$HOME/.codeium/windsurf/skills" "$XDG_CONFIG_HOME/opencode/skills"; do
    for spec in "$root"/skills/*/SKILL.md; do
        relative=${spec#"$root/skills/"}
        cmp "$spec" "$folder/$relative"
    done
    cmp "$root/skills/minecraft-fabric-mod/references/fabric-mod-json.md" \
        "$folder/minecraft-fabric-mod/references/fabric-mod-json.md"
    test ! -e "$folder/errorDocs"
    test ! -e "$folder/human-writing"
done
(cd "$workspace" && sh "$root/install.sh") > "$tmp/reinstall"
if grep -q '^write:' "$tmp/reinstall"; then cat "$tmp/reinstall"; exit 1; fi
codex_rules=$HOME/.codex/AGENTS.override.md
codex_profile=$HOME/.codex/agents/dev.toml
sh "$root/install.sh" --agent codex --main --dry-run > "$tmp/main-preview"
test -f "$codex_profile"
if grep -Fq '## Maximum CI/CD testing' "$codex_config"; then exit 1; fi
sh "$root/install.sh" --agent codex --main > "$tmp/main-install"
test ! -e "$codex_profile"
grep -Fxq 'User rules' "$codex_rules"
grep -Fq '# Dev' "$codex_config"
grep -Fq '## Architecture and stack research' "$codex_config"
grep -Fq '## Maximum CI/CD testing' "$codex_config"
grep -Fq 'Keep my \"quoted\" Codex instructions.' "$codex_config"
sh "$root/install.sh" --agent codex --main > "$tmp/main-reinstall"
if grep -Eq '^(write|retire):' "$tmp/main-reinstall"; then cat "$tmp/main-reinstall"; exit 1; fi
sh "$root/install.sh" --agent codex > "$tmp/subagent-install"
test -f "$codex_profile"
grep -Fxq 'User rules' "$codex_rules"
if grep -Fq '## Maximum CI/CD testing' "$codex_config"; then exit 1; fi
if sh "$root/install.sh" --agent claude --main > "$tmp/invalid-main" 2>&1; then exit 1; fi
if sh "$root/install.sh" --agent codex --main --no-personal > "$tmp/invalid-main" 2>&1; then exit 1; fi
printf '%s\n' 'Local SEO edit' > "$HOME/.agents/skills/seo/SKILL.md"
sh "$root/install.sh" --agent codex --no-personal --global-only --no-prompt-hooks
grep -Fxq 'Local SEO edit' "$HOME/.agents/skills/seo/SKILL.md"
if grep -q 'Bitzzdev repository workflow' "$HOME/.codex/AGENTS.override.md"; then exit 1; fi
test ! -s "$XDG_CONFIG_HOME/agent-skills/bitzzdev.md"
test ! -e "$HOME/.codex/agents/dev.toml"
printf '%s\n' 'User-owned Dev' > "$HOME/.codex/agents/dev.toml"
mkdir -p "$HOME/.local/bin"
printf '%s\n' '#!/bin/sh' '# Managed by devsk' > "$HOME/.local/bin/devsk"
sh "$root/install.sh" --agent codex --global-only --retire-legacy
test ! -e "$HOME/.local/bin/devsk"
grep -Fxq 'User-owned Dev' "$HOME/.codex/agents/dev.toml"
