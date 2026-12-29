#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd -P "$(dirname "$0")/.." && pwd)"
INSTALL="$ROOT_DIR/install.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
fail() { echo "FAIL: $1" >&2; exit 1; }
shopt -s nullglob

# A skill is personal when its skills/<name>.json declares personal: true.
is_personal_skill() {
  python3 - "$1" <<'PYEOF'
import sys, json
from pathlib import Path
try:
    data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    sys.exit(0 if data.get("personal") is True else 1)
except Exception:
    sys.exit(1)
PYEOF
}

all_skills=()
personal_skills=()
standard_skills=()
for skill_file in "$ROOT_DIR"/skills/*.json; do
  [[ -f "$skill_file" ]] || continue
  skill_name="$(basename "$skill_file" .json)"
  all_skills+=("$skill_name")
  if is_personal_skill "$skill_file"; then
    personal_skills+=("$skill_name")
  else
    standard_skills+=("$skill_name")
  fi
done
(( ${#all_skills[@]} > 0 )) || fail "no skills found"

HOME="$TMP/dry" "$INSTALL" --dry-run > "$TMP/dry.log"
[[ ! -e "$TMP/dry/.agents/skills" ]] || fail "dry run created a directory"
grep -q 'Would copy' "$TMP/dry.log" || fail "dry run did not list copies"
for name in "${personal_skills[@]}"; do
  ! grep -Eq "Would copy .*/${name}" "$TMP/dry.log" || fail "dry run listed personal skill: $name"
done

first_skill=""
for skill_file in "$ROOT_DIR"/skills/*.json; do first_skill="$(basename "$skill_file" .json)"; break; done
mkdir -p "$TMP/install/.agents/skills"
printf 'stale content\n' > "$TMP/install/.agents/skills/$first_skill.json"
mkdir -p "$TMP/install/.claude/skills"
ln -s "$TMP/install/missing-skill" "$TMP/install/.claude/skills/$first_skill.json"
mkdir -p "$TMP/install/.kiro/skills"
printf 'old content\n' > "$TMP/install/.kiro/skills/$first_skill.json"
HOME="$TMP/install" "$INSTALL" > "$TMP/install.log"
for target in "$TMP/install/.agents/skills" "$TMP/install/.claude/skills" "$TMP/install/.kiro/skills"; do
  for name in "${standard_skills[@]}"; do
    destination="$target/$name.json"
    [[ -f "$destination" && ! -L "$destination" ]] || fail "standard skill was not copied: $destination"
    cmp -s "$ROOT_DIR/skills/$name.json" "$destination" || fail "skill differs in $destination"
  done
  for name in "${personal_skills[@]}"; do
    destination="$target/$name.json"
    [[ ! -e "$destination" && ! -L "$destination" ]] || fail "personal skill was copied without --personal: $destination"
  done
done
grep -q 'stale content' "$TMP/install/.agents/skills/$first_skill.json" && fail "stale content was not removed"
grep -q 'old content' "$TMP/install/.kiro/skills/$first_skill.json" && fail "old content was not removed"
printf 'local edit\n' > "$TMP/install/.agents/skills/$first_skill.json"
HOME="$TMP/install" "$INSTALL" > "$TMP/repeat.log"
grep -q 'local edit' "$TMP/install/.agents/skills/$first_skill.json" && fail "repeat install did not replace the installed copy"
grep -q 'Existing skill folders replaced: ' "$TMP/repeat.log" || fail "repeat install did not report replacements"

HOME="$TMP/personal" "$INSTALL" --personal > "$TMP/personal.log"
for target in "$TMP/personal/.agents/skills" "$TMP/personal/.claude/skills" "$TMP/personal/.kiro/skills"; do
  for name in "${standard_skills[@]}"; do
    destination="$target/$name.json"
    [[ -f "$destination" && ! -L "$destination" ]] || fail "standard skill was not copied with --personal: $destination"
  done
  for name in "${personal_skills[@]}"; do
    destination="$target/$name.json"
    [[ -f "$destination" && ! -L "$destination" ]] || fail "personal skill was not copied with --personal: $destination"
    cmp -s "$ROOT_DIR/skills/$name.json" "$destination" || fail "skill differs with --personal: $destination"
  done
done

workspace="$TMP/workspace"
workspace_home="$TMP/workspace-home"
XDG_CONFIG_HOME="$workspace_home/.config" HOME="$workspace_home" "$INSTALL" --workspace "$workspace" > "$TMP/workspace.log"
for path in AGENTS.json CLAUDE.json CODEX.json COPILOT.json CURSOR.json GEMINI.json KIRO.json OPENCODE.json; do
  [[ -f "$workspace/rules/$path" ]] || fail "workspace rule missing: rules/$path"
done
registry="$workspace_home/.config/agent-skills/workspaces.json"
[[ -f "$registry" ]] || fail "workspace registry not created"
grep -q "refreshing workspace: $workspace" "$TMP/workspace.log" || fail "workspace was not refreshed"

hook_home="$TMP/prompt-home"
hook_workspace="$TMP/prompt-project"
hook_codex="$hook_home/codex config"
hook_claude="$hook_home/claude config"
mkdir -p "$hook_codex" "$hook_claude"
printf '%s\n' '{"hooks":{"UserPromptSubmit":[{"hooks":[{"type":"command","command":"existing-hook"}]}]}}' > "$hook_codex/hooks.json"
printf '%s\n' '{"keepSetting":true}' > "$hook_claude/settings.json"
hook_env=(env "HOME=$hook_home" "CODEX_HOME=$hook_codex" "CLAUDE_CONFIG_DIR=$hook_claude")
"${hook_env[@]}" "$INSTALL" --workspace "$hook_workspace" --prompt-hooks --dry-run > "$TMP/prompt-dry.log"
grep -q 'Would install prompt hook' "$TMP/prompt-dry.log" || fail "prompt hook dry run did not report installation"
[[ ! -e "$hook_workspace" ]] || fail "prompt hook dry run registered workspace"
for _ in 1 2; do
  "${hook_env[@]}" "$INSTALL" --workspace "$hook_workspace" --prompt-hooks > "$TMP/prompt.log"
done
python3 - "$hook_codex/hooks.json" "$hook_claude/settings.json" <<'PYEOF'
import json
import sys
from pathlib import Path

codex, claude = (json.loads(Path(path).read_text()) for path in sys.argv[1:])
for settings in (codex, claude):
    hooks = settings["hooks"]
    assert "PreToolUse" in hooks, hooks
    assert "PostToolUse" in hooks, hooks
    assert "Stop" in hooks, hooks
    bash_hooks = [h for h in hooks["PreToolUse"] if h.get("matcher") == "Bash"]
    assert bash_hooks, hooks
    assert "devsk block-push" in bash_hooks[0]["command"], bash_hooks
PYEOF

devsk_home="$TMP/devsk-home"
devsk_project="$TMP/devsk-project"
devsk_env=(env "HOME=$devsk_home" "XDG_CONFIG_HOME=$devsk_home/.config" "XDG_DATA_HOME=$devsk_home/.local/share")
"${devsk_env[@]}" "$ROOT_DIR/devsk" --repo "$ROOT_DIR" init "$devsk_project" --dry-run >/dev/null
[[ ! -e "$devsk_project" && ! -e "$devsk_home" ]] || fail "devsk dry run wrote files"
mkdir -p "$devsk_project"
(cd "$devsk_project" && "${devsk_env[@]}" "$ROOT_DIR/devsk" --repo "$ROOT_DIR" init) >/dev/null
[[ -x "$devsk_home/.local/bin/devsk" ]] || fail "devsk executable missing"
[[ -f "$devsk_home/.agents/skills/bitzzdev.json" ]] || fail "personal skill missing"

echo "all installer tests passed (${#all_skills[@]} skills, ${#personal_skills[@]} personal)"
