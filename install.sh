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
INSTALL_MCP=0
BREAK_SYSTEM=0
SYNC_SKILLS=0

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
    --mcp)
      INSTALL_MCP=1
      shift
      ;;
    --sync)
      shift
      ;;
    --break-system-packages)
      BREAK_SYSTEM=1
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
      INSTALL_MCP=1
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
      printf 'Usage: ./install.sh [--dry-run] [--prompt-hooks] [--shell] [--mcp] [--sync] [--break-system-packages] [--personal] [--everything] [--workspace [PATH] | --all [PATH] | --list-workspaces | --forget-workspace PATH]\n' >&2
      exit 2
      ;;
  esac
done

if [[ "$MODE" == "manage" ]] && ((INSTALL_PROMPT_HOOKS || INSTALL_SHELL || INSTALL_MCP)); then
  echo "Prompt hook, shell, and MCP installation cannot be combined with workspace registry management commands" >&2
  exit 2
fi

if [[ "$MODE" == "manage" ]]; then
  manage_args=(--source "$ROOT_DIR" "$MANAGE_ACTION")
  if [[ "$MANAGE_ACTION" == "--forget" ]]; then manage_args+=("$WORKSPACE"); fi
  if ((DRY_RUN)); then manage_args+=(--dry-run); fi
  python3 "$ROOT_DIR/scripts/install_agent_instructions.py" "${manage_args[@]}"
  exit $?
fi

if [[ "$MODE" == "workspace" || "$MODE" == "all" ]]; then
  [[ -n "$WORKSPACE" ]] || WORKSPACE="$PWD"
  python_args=(--source "$ROOT_DIR" --target "$WORKSPACE")
else
  python_args=(--source "$ROOT_DIR" --refresh-registered)
fi
if ((DRY_RUN)); then python_args+=(--dry-run); fi
python3 "$ROOT_DIR/scripts/install_agent_instructions.py" "${python_args[@]}"


if ((INSTALL_PROMPT_HOOKS)); then
  hook_args=(--source "$ROOT_DIR/prompt-context.json")
  if ((DRY_RUN)); then hook_args+=(--dry-run); fi
  python3 "$ROOT_DIR/scripts/install_prompt_hooks.py" "${hook_args[@]}"
fi

if ((INSTALL_SHELL)); then
  shell_args=()
  if ((DRY_RUN)); then shell_args+=(--dry-run); fi
  bash "$ROOT_DIR/shell/install.sh" "${shell_args[@]}"
fi

if ((INSTALL_MCP)); then
  if ((DRY_RUN)); then
    echo "Would install MCP server watcher (y/n prompt for --break-system-packages if needed)"
  else
    echo "Installing MCP server watcher..."
    python3 "$ROOT_DIR/scripts/mcp_watcher.py" status >/dev/null 2>&1 || true
    # MCP dependencies are installed via pip; prompt for --break-system-packages if needed
    if [[ -f "$ROOT_DIR/skills/mcp-server/requirements.txt" ]] || [[ -d "$ROOT_DIR/mcp-server" ]]; then
      MCP_REQ="$ROOT_DIR/skills/mcp-server/requirements.txt"
      [[ -f "$MCP_REQ" ]] || MCP_REQ="$ROOT_DIR/mcp-server/requirements.txt"
      if [[ -f "$MCP_REQ" ]]; then
        if ! python3 -m pip install --disable-pip-version-check -r "$MCP_REQ" >/dev/null 2>&1; then
          if ((BREAK_SYSTEM)); then
            echo "pip install failed; retrying with --break-system-packages (flag set)"
            python3 -m pip install --disable-pip-version-check --break-system-packages -r "$MCP_REQ" || true
          else
            read -r -p "pip install failed (externally-managed-environment). Retry with --break-system-packages? [y/N] " answer
            case "$answer" in
              [yY]|[yY][eE][sS])
                python3 -m pip install --disable-pip-version-check --break-system-packages -r "$MCP_REQ" || true
                ;;
              *)
                echo "Skipping MCP dependency install; MCP server may lack required packages."
                ;;
            esac
          fi
        fi
      fi
    fi
  fi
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

# A skill is personal when its skills/<name>.json declares personal: true.
is_personal_skill() {
  python3 - "$1" <<'PYEOF'
import sys, json
try:
    data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    sys.exit(0 if data.get("personal") is True else 1)
except Exception:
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
for skill_file in "$ROOT_DIR"/skills/*.json; do
  [[ -f "$skill_file" ]] || continue
  skill_count=$((skill_count + 1))
done
if ((skill_count == 0)); then
  echo "No skills found in skills/ directory" >&2
  exit 1
fi

# Force-clone: remove stale skill directories first so we always install latest
for skill_file in "$ROOT_DIR"/skills/*.json; do
  [[ -f "$skill_file" ]] || continue
  skill_name="$(basename "$skill_file" .json)"
  for target_dir in \
    "$HOME/.agents/skills" \
    "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills" \
    "$HOME/.kiro/skills" \
    "${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}/skills" \
    "$HOME/.cursor/skills" \
    "$HOME/.github/skills" \
    "$HOME/.gemini/skills" \
    "$HOME/.gemini/antigravity-cli/skills" \
    "$HOME/.gemini/config/skills" \
    "$HOME/.copilot/skills" \
    "$HOME/.windsurf/skills"; do
    dest="$target_dir/$skill_name.json"
    if [[ -e "$dest" || -L "$dest" ]]; then
      if ((DRY_RUN)); then
        echo "Would remove stale: $dest"
      else
        rm -rf -- "$dest"
        replaced=$((replaced + 1))
      fi
    fi
  done
done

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
  for skill_file in "$ROOT_DIR"/skills/*.json; do
    [[ -f "$skill_file" ]] || continue
    skill_name="$(basename "$skill_file" .json)"
    if [[ "$PERSONAL" == "0" ]]; then
      if python3 - "$skill_file" <<'PYEOF' >/dev/null 2>&1
import sys, json
try:
    data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    sys.exit(0 if data.get("personal") is True else 1)
except Exception:
    sys.exit(1)
PYEOF
      then
        continue
      fi
    fi
    destination="$target/$skill_name.json"
    if ((DRY_RUN)); then
      printf 'Would copy %s to %s\n' "$skill_file" "$target/"
      continue
    fi
    cp -- "$skill_file" "$target/"
    copied=$((copied + 1))
  done
done
printf '\nSkills found: %d\nSkill copies installed: %d\nExisting skill folders replaced: %d\n' "$skill_count" "$copied" "$replaced"

# Sync skills from remotes in parallel (after skills are installed locally)
if ((SYNC_SKILLS)); then
  if ((DRY_RUN)); then
    echo "Would sync skills from GitHub and GitLab remotes in parallel"
  else
    echo "Syncing skills from remotes in parallel..."
    python3 "$ROOT_DIR/scripts/sync_skills.py" --all &
    SYNC_PID=$!
    wait $SYNC_PID || echo "Warning: skills sync completed with warnings"
  fi
fi

