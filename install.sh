#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -P "$(dirname "$0")" && pwd)"
DRY_RUN=0
INSTALL_RULES=0
PERSONAL=0

while (($#)); do
  case "$1" in
    --all)
      INSTALL_RULES=1
      shift
      ;;
    --personal)
      PERSONAL=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    *)
      printf 'Usage: ./install.sh [--dry-run] [--personal] [--all]\n' >&2
      exit 2
      ;;
  esac
done

# Pull the latest commits so the installed skills/rules are current.
if [[ -e "$ROOT_DIR/.git" ]] && ! ((DRY_RUN)); then
  current_branch=$(git -C "$ROOT_DIR" symbolic-ref --quiet --short HEAD || :)
  remote=$(git -C "$ROOT_DIR" config --get "branch.${current_branch}.remote" 2>/dev/null || echo origin)
  if [[ -n "$current_branch" && -n "$remote" ]]; then
    timeout -s KILL 5 git -C "$ROOT_DIR" pull --ff-only "$remote" "$current_branch" >/dev/null 2>&1 || true
  fi
fi

# Read categorized lists into bash arrays.
standard_skills=()
rule_skills=()
personal_skills=()
section="none"
while IFS= read -r line; do
  case "$line" in
    STANDARD:) section="standard" ;;
    RULE:) section="rule" ;;
    PERSONAL:) section="personal" ;;
    "") continue ;;
    *)
      case "$section" in
        standard) standard_skills+=("$line") ;;
        rule) rule_skills+=("$line") ;;
        personal) personal_skills+=("$line") ;;
      esac ;;
  esac
done < <(cd "$ROOT_DIR" && python3 -c '
import json
from pathlib import Path
standard = []
rule = []
personal = []
for f in sorted(Path("skills").glob("*.json")):
    data = json.loads(f.read_text(encoding="utf-8"))
    name = f.stem
    if data.get("personal") is True:
        personal.append(name)
    elif data.get("category") == "rules":
        rule.append(name)
    else:
        standard.append(name)
print("STANDARD:")
print("\n".join(standard))
print("RULE:")
print("\n".join(rule))
print("PERSONAL:")
print("\n".join(personal))
')

skill_count=${#standard_skills[@]}
rule_count=${#rule_skills[@]}
personal_count=${#personal_skills[@]}
copied=0
if ((skill_count == 0 && rule_count == 0)); then
  echo "No skills found in skills/ directory" >&2
  exit 1
fi

# Skills to copy to each agent's skills/ directory: standard skills, plus
# personal skills when --personal is given.
skills_to_copy=("${standard_skills[@]}")
if [[ "$PERSONAL" == "1" ]]; then
  skills_to_copy+=("${personal_skills[@]}")
fi

# Actual skills go to each agent's skills/ directory.
skill_targets=(
  "$HOME/.agents/skills"
  "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills"
  "$HOME/.kiro/skills"
  "${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}/skills"
  "$HOME/.cursor/skills"
  "$HOME/.github/skills"
  "$HOME/.gemini/skills"
  "$HOME/.gemini/antigravity-cli/skills"
  "$HOME/.gemini/config/skills"
  "$HOME/.copilot/skills"
  "$HOME/.windsurf/skills"
)
for target in "${skill_targets[@]}"; do
  if ((DRY_RUN)); then
    printf 'Target: %s\n' "$target"
  else
    mkdir -p "$target"
  fi
  for name in "${skills_to_copy[@]}"; do
    destination="$target/$name.json"
    if ((DRY_RUN)); then
      printf 'Would copy %s to %s\n' "$ROOT_DIR/skills/$name.json" "$target/"
    else
      cp -- "$ROOT_DIR/skills/$name.json" "$destination"
      copied=$((copied + 1))
    fi
    skill_md="$ROOT_DIR/skills/$name/SKILL.md"
    if [[ -f "$skill_md" ]]; then
      dest_md_dir="$target/$name"
      if ((DRY_RUN)); then
        printf 'Would copy %s to %s/\n' "$skill_md" "$dest_md_dir"
      else
        if [[ -L "$dest_md_dir" ]]; then rm -f -- "$dest_md_dir"; fi
        mkdir -p "$dest_md_dir"
        cp -- "$skill_md" "$dest_md_dir/SKILL.md"
        copied=$((copied + 1))
      fi
    fi
  done
done

# Rule-like skills (category: rules) go to each agent's rules/ directory (--all only).
if ((INSTALL_RULES)); then
  rule_targets=(
    "$HOME/.agents/rules"
    "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/rules"
    "$HOME/.kiro/rules"
    "${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}/rules"
    "$HOME/.cursor/rules"
    "$HOME/.github/rules"
    "$HOME/.gemini/rules"
    "$HOME/.gemini/antigravity-cli/rules"
    "$HOME/.gemini/config/rules"
    "$HOME/.copilot/rules"
    "$HOME/.windsurf/rules"
  )
  for target in "${rule_targets[@]}"; do
    if ((DRY_RUN)); then
      printf 'Target: %s\n' "$target"
    else
      mkdir -p "$target"
    fi
    for name in "${rule_skills[@]}"; do
      if [[ "$PERSONAL" == "0" ]]; then
        for pname in "${personal_skills[@]}"; do
          if [[ "$name" == "$pname" ]]; then
            continue 2
          fi
        done
      fi
      destination="$target/$name.json"
      if ((DRY_RUN)); then
        printf 'Would copy %s to %s\n' "$ROOT_DIR/skills/$name.json" "$target/"
      else
        cp -- "$ROOT_DIR/skills/$name.json" "$destination"
        copied=$((copied + 1))
      fi
    done
  done
fi

printf '\nSkills found: %d (rule skills: %d)\nSkill copies installed: %d\n' "$skill_count" "$rule_count" "$copied"
