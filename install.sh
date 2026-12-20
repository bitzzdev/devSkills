#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -P "$(dirname "$0")" && pwd)"
DRY_RUN=0
MODE="skills"
WORKSPACE=""
MANAGE_ACTION=""
INSTALL_PROMPT_HOOKS=0
PERSONAL=0
INSTALL_SHELL=0
INSTALL_LAUNCHER=0

while (($#)); do
  case "$1" in
    --prompt-hooks)
      INSTALL_PROMPT_HOOKS=1
      shift
      ;;
    --shell)
      INSTALL_SHELL=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --workspace)
      MODE="workspace"
      shift
      if (($#)) && [[ "$1" != --* ]]; then WORKSPACE="$1"; shift; else WORKSPACE="$PWD"; fi
      ;;
    --all)
      MODE="all"
      shift
      if (($#)) && [[ "$1" != --* ]]; then WORKSPACE="$1"; shift; else WORKSPACE="$PWD"; fi
      ;;
    --everything)
      MODE="all"
      INSTALL_LAUNCHER=1
      PERSONAL=1
      INSTALL_SHELL=1
      INSTALL_PROMPT_HOOKS=1
      shift
      if (($#)) && [[ "$1" != --* ]]; then WORKSPACE="$1"; shift; else WORKSPACE="$PWD"; fi
      ;;
    --personal)
      PERSONAL=1
      shift
      ;;
    --list-workspaces)
      MODE="manage"
      MANAGE_ACTION="--list"
      shift
      ;;
    --forget-workspace)
      MODE="manage"
      MANAGE_ACTION="--forget"
      shift
      if (($#)) && [[ "$1" != --* ]]; then WORKSPACE="$1"; shift; else
        echo "--forget-workspace requires a path" >&2
        exit 2
      fi
      ;;
    *)
      printf 'Usage: ./install.sh [--dry-run] [--prompt-hooks] [--shell] [--personal] [--everything] [--workspace [PATH] | --all [PATH] | --list-workspaces | --forget-workspace PATH]\n' >&2
      exit 2
      ;;
  esac
done

if [[ "$MODE" == "manage" ]] && ((INSTALL_PROMPT_HOOKS || INSTALL_SHELL)); then
  echo "Prompt hook and shell installation cannot be combined with workspace registry management commands" >&2
  exit 2
fi

if [[ "$MODE" == "manage" ]]; then
  manage_args=(--source "$ROOT_DIR/agent-instructions" "$MANAGE_ACTION")
  if [[ "$MANAGE_ACTION" == "--forget" ]]; then manage_args+=("$WORKSPACE"); fi
  if ((DRY_RUN)); then manage_args+=(--dry-run); fi
  python3 "$ROOT_DIR/scripts/install_agent_instructions.py" "${manage_args[@]}"
  exit $?
fi

if [[ "$MODE" == "workspace" || "$MODE" == "all" ]]; then
  [[ -n "$WORKSPACE" ]] || WORKSPACE="$PWD"
  python_args=(--source "$ROOT_DIR/agent-instructions" --target "$WORKSPACE")
else
  python_args=(--source "$ROOT_DIR/agent-instructions" --refresh-registered)
fi
if ((DRY_RUN)); then python_args+=(--dry-run); fi
python3 "$ROOT_DIR/scripts/install_agent_instructions.py" "${python_args[@]}"

if ((INSTALL_PROMPT_HOOKS)); then
  hook_args=(--source "$ROOT_DIR/agent-instructions/prompt-context.json")
  if ((DRY_RUN)); then hook_args+=(--dry-run); fi
  python3 "$ROOT_DIR/scripts/install_prompt_hooks.py" "${hook_args[@]}"
fi

if ((INSTALL_SHELL)); then
  shell_args=()
  if ((DRY_RUN)); then shell_args+=(--dry-run); fi
  bash "$ROOT_DIR/shell/install.sh" "${shell_args[@]}"
fi

if ((INSTALL_LAUNCHER)); then
  if ((DRY_RUN)); then
    printf 'Would configure Aider to read AGENTS.md in %s if no config exists\n' "$WORKSPACE"
  elif [[ ! -e "$WORKSPACE/.aider.conf.yml" && ! -L "$WORKSPACE/.aider.conf.yml" ]]; then
    (set -o noclobber; printf 'read:\n  - AGENTS.md\n' > "$WORKSPACE/.aider.conf.yml")
  fi
fi

if [[ "$MODE" == "workspace" ]]; then
  exit 0
fi

# A skill is personal when its SKILL.md frontmatter declares personal: true.
# This keeps the installer free of any hardcoded personal-skill list so new
# personal skills can be added later by dropping in a marked skill folder.
is_personal_skill() {
  python3 - "$1" <<'PYEOF'
import sys
from pathlib import Path
text = Path(sys.argv[1]).read_text(encoding="utf-8")
if not text.startswith("---\n"):
    sys.exit(1)
parts = text.split("---", 2)
if len(parts) < 3:
    sys.exit(1)
for line in parts[1].splitlines():
    stripped = line.strip()
    if stripped == "personal: true" or stripped.startswith("personal: true "):
        sys.exit(0)
sys.exit(1)
PYEOF
}

# Match common HTTPS and SSH spellings of the same GitHub or GitLab origin.
origin_key() {
  local origin
  origin=$(git -C "$1" remote get-url origin 2>/dev/null) || return
  origin="${origin%/}"
  case "$origin" in
    https://github.com/*|https://gitlab.com/*) origin="${origin#https://}" ;;
    ssh://git@github.com/*|ssh://git@gitlab.com/*) origin="${origin#ssh://git@}" ;;
    git@github.com:*|git@gitlab.com:*) origin="${origin#git@}"; origin="${origin/:/\/}" ;;
  esac
  printf '%s\n' "${origin%.git}"
}

refresh_existing_checkout() {
  local target="$1" target_branch target_upstream target_head status
  if [[ "$target" -ef "$ROOT_DIR" ]]; then
    return
  fi
  if [[ -z "$source_origin" || "$source_ref" == refs/heads/ || "$source_origin" != "$(origin_key "$target" || :)" ]]; then
    printf 'Keeping independent Git skills checkout at %s.\n' "$target"
    return
  fi
  target_branch=$(git -C "$target" symbolic-ref --quiet --short HEAD || :)
  target_upstream=$(git -C "$target" config --get "branch.$target_branch.merge" || :)
  if [[ "$source_ref" != "${target_upstream:-refs/heads/$target_branch}" || -z "$target_branch" ]]; then
    printf 'Keeping the existing branch in %s.\n' "$target"
    return
  fi
  status=$(git -C "$target" status --porcelain)
  if [[ -n "$status" ]]; then
    printf 'Keeping local edits in %s.\n' "$target"
    return
  fi
  target_head=$(git -C "$target" rev-parse --verify HEAD)
  if [[ "$target_head" == "$source_tip" ]]; then
    printf 'Skills checkout %s already at %s.\n' "$target" "$source_tip"
    return
  fi
  if ((DRY_RUN)); then
    printf 'Would fast-forward %s from the local skills checkout when possible.\n' "$target"
    return
  fi
  git -C "$target" fetch --no-tags --no-write-fetch-head "$ROOT_DIR" "$source_tip"
  if git -C "$target" merge-base --is-ancestor "$target_head" "$source_tip"; then
    git -C "$target" merge --ff-only "$source_tip"
    printf 'Updated %s from the local skills checkout to %s.\n' "$target" "$source_tip"
  else
    printf 'Keeping local history in %s.\n' "$target"
  fi
}

source_origin=""
source_ref=""
source_tip=""
if [[ -e "$ROOT_DIR/.git" ]]; then
  source_origin=$(origin_key "$ROOT_DIR" || :)
  source_branch=$(git -C "$ROOT_DIR" symbolic-ref --quiet --short HEAD || :)
  source_ref=$(git -C "$ROOT_DIR" config --get "branch.$source_branch.merge" || :)
  source_ref="${source_ref:-refs/heads/$source_branch}"
  source_tip=$(git -C "$ROOT_DIR" rev-parse --verify HEAD)
fi

shopt -s nullglob
copied=0
replaced=0
skill_count=0
for skill_file in "$ROOT_DIR"/*/SKILL.md; do
  [[ -f "$skill_file" ]] || continue
  skill_count=$((skill_count + 1))
done
if ((skill_count == 0)); then
  echo "No skill directories containing SKILL.md found in $ROOT_DIR" >&2
  exit 1
fi

targets=(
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
for target in "${targets[@]}"; do
  if [[ -e "$target/.git" ]]; then
    refresh_existing_checkout "$target"
    continue
  fi
  if ((DRY_RUN)); then printf 'Target: %s\n' "$target"; else mkdir -p "$target"; fi
  for skill_file in "$ROOT_DIR"/*/SKILL.md; do
    [[ -f "$skill_file" ]] || continue
    skill_dir="$(dirname "$skill_file")"
    skill_name="$(basename "$skill_dir")"
    if [[ "$PERSONAL" == "0" ]] && is_personal_skill "$skill_file"; then
      continue
    fi
    destination="$target/$skill_name"
    if [[ ! -L "$destination" && -e "$destination/.git" ]]; then
      printf 'Using existing Git skill at %s.\n' "$destination"
      continue
    fi
    if ((DRY_RUN)); then
      if [[ -e "$destination" || -L "$destination" ]]; then printf 'Would remove existing skill: %s\n' "$destination"; fi
      printf 'Would copy %s to %s\n' "$skill_dir" "$target/"
      continue
    fi
    if [[ -e "$destination" || -L "$destination" ]]; then
      rm -rf -- "$destination"
      replaced=$((replaced + 1))
    fi
    cp -R -- "$skill_dir" "$target/"
    copied=$((copied + 1))
  done
done
printf '\nSkills found: %d\nSkill copies installed: %d\nExisting skill folders replaced: %d\n' "$skill_count" "$copied" "$replaced"
