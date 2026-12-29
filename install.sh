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
COPY_AGENTS_MD=0
INSTALL_RULES=0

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
      SYNC_SKILLS=1
      shift
      ;;
    --copy-agents-md)
      COPY_AGENTS_MD=1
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
      INSTALL_RULES=1
      shift
      if (($#)) && [[ "$1" != --* ]]; then WORKSPACE="$1"; shift; else WORKSPACE="$PWD"; fi
      ;;
    --everything)
      MODE="all"
      INSTALL_RULES=1
      INSTALL_LAUNCHER=1
      PERSONAL=1
      INSTALL_SHELL=1
      INSTALL_MCP=1
      COPY_AGENTS_MD=1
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
      printf 'Usage: ./install.sh [--dry-run] [--prompt-hooks] [--shell] [--mcp] [--sync] [--copy-agents-md] [--break-system-packages] [--personal] [--everything] [--workspace [PATH] | --all [PATH] | --list-workspaces | --forget-workspace PATH]\n' >&2
      exit 2
      ;;
  esac
done

if [[ "$MODE" == "manage" ]] && ((INSTALL_PROMPT_HOOKS || INSTALL_SHELL || INSTALL_MCP || COPY_AGENTS_MD)); then
  echo "Prompt hook, shell, MCP, and agents.md installation cannot be combined with workspace registry management commands" >&2
  exit 2
fi

if [[ "$MODE" == "manage" ]]; then
  manage_args=(--source "$ROOT_DIR" "$MANAGE_ACTION")
  if [[ "$MANAGE_ACTION" == "--forget" ]]; then manage_args+=("$WORKSPACE"); fi
  if ((DRY_RUN)); then manage_args+=(--dry-run); fi
  python3 "$ROOT_DIR/scripts/install_agent_instructions.py" "${manage_args[@]}"
  exit $?
fi

# Rule/template installation (agent rules dirs) only with --all
if ((INSTALL_RULES)); then
  if [[ "$MODE" == "workspace" || "$MODE" == "all" ]]; then
    [[ -n "$WORKSPACE" ]] || WORKSPACE="$PWD"
    python_args=(--source "$ROOT_DIR" --target "$WORKSPACE")
  else
    python_args=(--source "$ROOT_DIR" --refresh-registered)
  fi
  if ((DRY_RUN)); then python_args+=(--dry-run); fi
  python3 "$ROOT_DIR/scripts/install_agent_instructions.py" "${python_args[@]}"
fi

# Copy AGENTS.md to workspaces
if ((COPY_AGENTS_MD)); then
  if ((DRY_RUN)); then
    echo "Would copy AGENTS.md to registered workspaces"
  else
    echo "Copying AGENTS.md to registered workspaces..."
    REGISTRY="${XDG_CONFIG_HOME:-$HOME/.config}/agent-skills/workspaces.json"
    if [[ -f "$REGISTRY" ]]; then
      while IFS= read -r ws; do
        [[ -z "$ws" ]] && continue
        [[ -d "$ws" ]] || continue
        if [[ -f "$ROOT_DIR/AGENTS.md" ]] && [[ "$(cd -P "$ws" && pwd)" != "$(cd -P "$ROOT_DIR" && pwd)" ]]; then
          cp "$ROOT_DIR/AGENTS.md" "$ws/AGENTS.md"
          echo "  AGENTS.md -> $ws/AGENTS.md"
        fi
      done < <(python3 -c "import json; d=json.load(open('$REGISTRY')); [print(w) for w in d.get('workspaces',[])]")
    fi
  fi
fi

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
    echo "Would install MCP server watcher for agents (y/n prompt for --break-system-packages if needed)"
  else
    echo "Installing MCP server watcher for agents..."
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

    # Install MCP server config per agent
    MCP_SERVER_PATH="$ROOT_DIR/scripts/mcp-server/server.py"
    [[ -f "$MCP_SERVER_PATH" ]] || MCP_SERVER_PATH="$ROOT_DIR/mcp-server/server.py"

    if [[ -f "$MCP_SERVER_PATH" ]]; then
      MCP_SERVER_ABS="$(cd -P "$(dirname "$MCP_SERVER_PATH")" && pwd)/$(basename "$MCP_SERVER_PATH")"
    else
      MCP_SERVER_ABS=""
    fi

    if [[ -n "$MCP_SERVER_ABS" ]]; then
      echo "MCP server at: $MCP_SERVER_ABS"

      # Codex: ~/.codex/config.toml (TOML format)
      CODEX_DIR="${CODEX_HOME:-$HOME/.codex}"
      CODEX_CONFIG="$CODEX_DIR/config.toml"
      if [[ -f "$CODEX_CONFIG" ]] || ((DRY_RUN)); then
        if ((DRY_RUN)); then
          echo "Would update Codex MCP config at $CODEX_CONFIG"
        else
          mkdir -p "$CODEX_DIR"
          python3 - "$CODEX_CONFIG" "$MCP_SERVER_ABS" <<'PYEOF'
import sys, os
from pathlib import Path

config_path = Path(sys.argv[1])
mcp_server = sys.argv[2]

# Read existing TOML preserving content
text = config_path.read_text(encoding="utf-8") if config_path.exists() else ""

# Fix any unquoted project path keys: [projects./path] -> [projects."/path"]
import re as _re
def _quote_project_keys(_t):
    def _repl(_m):
        _key = _m.group(1)
        if not (_key.startswith('"') and _key.endswith('"')):
            return f'[projects."{_key}"]'
        return _m.group(0)
    return _re.sub(r'\[projects\.([^\]]+)\]', _repl, _t)

text = _quote_project_keys(text)

# Parse or build minimal TOML structure
# Simple approach: append or replace [mcp_servers.devsk] block
marker = "[mcp_servers.devsk]"
new_block = f"""[mcp_servers.devsk]
command = "python3"
args = ["{mcp_server}"]
startup_timeout_sec = 60
"""

if marker in text:
    # Replace existing block
    lines = text.splitlines(keepends=True)
    out = []
    skip = False
    for line in lines:
        if line.strip() == marker:
            skip = True
            out.append(new_block)
            continue
        if skip:
            if line.strip().startswith("[") and line.strip() != marker:
                skip = False
                out.append(line)
            continue
        out.append(line)
    text = "".join(out)
else:
    text = text.rstrip() + "\n\n" + new_block

config_path.write_text(text, encoding="utf-8")
print(f"Updated Codex MCP config at {config_path}")
PYEOF
        fi
      fi

      # Claude Code: ~/.claude/settings.json (JSON format)
      CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
      CLAUDE_CONFIG="$CLAUDE_DIR/settings.json"
      if ((DRY_RUN)); then
        echo "Would update Claude Code MCP config at $CLAUDE_CONFIG"
      else
        mkdir -p "$CLAUDE_DIR"
        python3 - "$CLAUDE_CONFIG" "$MCP_SERVER_ABS" <<'PYEOF'
import sys, json
from pathlib import Path

config_path = Path(sys.argv[1])
mcp_server = sys.argv[2]

existing = {}
if config_path.exists():
    try:
        existing = json.loads(config_path.read_text(encoding="utf-8"))
    except (json.JSONDecodeError, OSError):
        existing = {}
if not isinstance(existing, dict):
    existing = {}

existing.setdefault("mcpServers", {})
existing["mcpServers"]["devsk"] = {
    "command": "python3",
    "args": [mcp_server]
}

config_path.write_text(json.dumps(existing, indent=2) + "\n", encoding="utf-8")
print(f"Updated Claude Code MCP config at {config_path}")
PYEOF
      fi

      # OpenCode: ~/.opencode/config.json
      OPENCODE_DIR="${OPENCODE_HOME:-$HOME/.opencode}"
      OPENCODE_CONFIG="$OPENCODE_DIR/config.json"
      if ((DRY_RUN)); then
        echo "Would update OpenCode MCP config at $OPENCODE_CONFIG"
      else
        mkdir -p "$OPENCODE_DIR"
        python3 - "$OPENCODE_CONFIG" "$MCP_SERVER_ABS" <<'PYEOF'
import sys, json
from pathlib import Path

config_path = Path(sys.argv[1])
mcp_server = sys.argv[2]

existing = {}
if config_path.exists():
    try:
        existing = json.loads(config_path.read_text(encoding="utf-8"))
    except (json.JSONDecodeError, OSError):
        existing = {}
if not isinstance(existing, dict):
    existing = {}

existing.setdefault("mcpServers", {})
existing["mcpServers"]["devsk"] = {
    "command": "python3",
    "args": [mcp_server]
}

config_path.write_text(json.dumps(existing, indent=2) + "\n", encoding="utf-8")
print(f"Updated OpenCode MCP config at {config_path}")
PYEOF
      fi

      # Aider: ~/.aider.conf.yml (YAML format)
      AIDER_CONFIG="$HOME/.aider.conf.yml"
      if ((DRY_RUN)); then
        echo "Would update Aider MCP config at $AIDER_CONFIG"
      else
        python3 - "$AIDER_CONFIG" "$MCP_SERVER_ABS" <<'PYEOF'
import sys, os
from pathlib import Path

config_path = Path(sys.argv[1])
mcp_server = sys.argv[2]

text = config_path.read_text(encoding="utf-8") if config_path.exists() else ""

# Simple YAML append for mcp_servers
marker = "mcp_servers:"
if marker in text:
    # Replace existing mcp_servers block (naive: remove from marker to next top-level key or EOF)
    lines = text.splitlines(keepends=True)
    out = []
    skip = False
    for line in lines:
        stripped = line.strip()
        if stripped == marker:
            skip = True
            out.append(f"mcp_servers:\n  devsk:\n    command: python3\n    args:\n      - {mcp_server}\n")
            continue
        if skip:
            if stripped and not stripped.startswith(" ") and not stripped.startswith("\t"):
                skip = False
                out.append(line)
            continue
        out.append(line)
    text = "".join(out)
else:
    text = text.rstrip() + f"""

mcp_servers:
  devsk:
    command: python3
    args:
      - {mcp_server}
"""

config_path.write_text(text, encoding="utf-8")
print(f"Updated Aider MCP config at {config_path}")
PYEOF
      fi

      # Kilo: ~/.kilo/config.json
      KILO_CONFIG="$HOME/.kilo/config.json"
      if ((DRY_RUN)); then
        echo "Would update Kilo MCP config at $KILO_CONFIG"
      else
        mkdir -p "$HOME/.kilo"
        python3 - "$KILO_CONFIG" "$MCP_SERVER_ABS" <<'PYEOF'
import sys, json
from pathlib import Path

config_path = Path(sys.argv[1])
mcp_server = sys.argv[2]

existing = {}
if config_path.exists():
    try:
        existing = json.loads(config_path.read_text(encoding="utf-8"))
    except (json.JSONDecodeError, OSError):
        existing = {}
if not isinstance(existing, dict):
    existing = {}

existing.setdefault("mcpServers", {})
existing["mcpServers"]["devsk"] = {
    "command": "python3",
    "args": [mcp_server]
}

config_path.write_text(json.dumps(existing, indent=2) + "\n", encoding="utf-8")
print(f"Updated Kilo MCP config at {config_path}")
PYEOF
      fi

      # Pi CLI: ~/.pi/config.json
      PI_CONFIG="$HOME/.pi/config.json"
      if ((DRY_RUN)); then
        echo "Would update Pi CLI MCP config at $PI_CONFIG"
      else
        mkdir -p "$HOME/.pi"
        python3 - "$PI_CONFIG" "$MCP_SERVER_ABS" <<'PYEOF'
import sys, json
from pathlib import Path

config_path = Path(sys.argv[1])
mcp_server = sys.argv[2]

existing = {}
if config_path.exists():
    try:
        existing = json.loads(config_path.read_text(encoding="utf-8"))
    except (json.JSONDecodeError, OSError):
        existing = {}
if not isinstance(existing, dict):
    existing = {}

existing.setdefault("mcpServers", {})
existing["mcpServers"]["devsk"] = {
    "command": "python3",
    "args": [mcp_server]
}

config_path.write_text(json.dumps(existing, indent=2) + "\n", encoding="utf-8")
print(f"Updated Pi CLI MCP config at {config_path}")
PYEOF
      fi
    else
      echo "MCP server not found at $MCP_SERVER_PATH; skipping agent MCP config"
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
from pathlib import Path
try:
    data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    sys.exit(0 if data.get("personal") is True else 1)
except Exception:
    sys.exit(1)
PYEOF
}

# A skill is a rule when its skills/<name>.json declares category: rules.
is_rule_skill() {
  python3 - "$1" <<'PYEOF'
import sys, json
from pathlib import Path
try:
    data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    sys.exit(0 if data.get("category") == "rules" else 1)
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
rule_count=0
for skill_file in "$ROOT_DIR"/skills/*.json; do
  [[ -f "$skill_file" ]] || continue
  if is_rule_skill "$skill_file"; then
    rule_count=$((rule_count + 1))
  else
    skill_count=$((skill_count + 1))
  fi
done
if ((skill_count == 0 && rule_count == 0)); then
  echo "No skills found in skills/ directory" >&2
  exit 1
fi

# Actual skills (category: skill) go to each agent's skills/ directory.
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
  if [[ -e "$target/.git" ]]; then
    refresh_existing_checkout "$target"
    continue
  fi
  if ((DRY_RUN)); then
    printf 'Target: %s\n' "$target"
  else
    mkdir -p "$target"
  fi
  for skill_file in "$ROOT_DIR"/skills/*.json; do
    [[ -f "$skill_file" ]] || continue
    # Skip rule skills here; they are installed to agent rules/ directories with --all.
    if is_rule_skill "$skill_file"; then
      continue
    fi
    skill_name="$(basename "$skill_file" .json)"
    if [[ "$PERSONAL" == "0" ]] && is_personal_skill "$skill_file"; then
      continue
    fi
    if [[ ! -L "$target/$skill_name" && -e "$target/$skill_name/.git" ]]; then
      printf 'Keeping standalone Git skill at %s\n' "$target/$skill_name"
      continue
    fi
    destination="$target/$skill_name.json"
    if ((DRY_RUN)); then
      printf 'Would copy %s to %s\n' "$skill_file" "$target/"
    else
      if [[ -L "$destination" ]]; then rm -- "$destination"; fi
      cp -- "$skill_file" "$target/"
      copied=$((copied + 1))
    fi
    # Copy SKILL.md router/parent document
    skill_md="$ROOT_DIR/skills/$skill_name/SKILL.md"
    if [[ -f "$skill_md" ]]; then
      dest_md_dir="$target/$skill_name"
      if ((DRY_RUN)); then
        printf 'Would copy %s to %s/\n' "$skill_md" "$dest_md_dir"
      else
        if [[ -L "$dest_md_dir" ]]; then rm -- "$dest_md_dir"; fi
        mkdir -p "$dest_md_dir"
        if [[ -L "$dest_md_dir/SKILL.md" ]]; then rm -- "$dest_md_dir/SKILL.md"; fi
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
    if [[ -e "$target/.git" ]]; then
      refresh_existing_checkout "$target"
      continue
    fi
    if ((DRY_RUN)); then
      printf 'Target: %s\n' "$target"
    else
      mkdir -p "$target"
    fi
    for skill_file in "$ROOT_DIR"/skills/*.json; do
      [[ -f "$skill_file" ]] || continue
      # Only rule skills go to agent rules/ directories.
      if ! is_rule_skill "$skill_file"; then
        continue
      fi
      skill_name="$(basename "$skill_file" .json)"
      if [[ "$PERSONAL" == "0" ]] && is_personal_skill "$skill_file"; then
        continue
      fi
      destination="$target/$skill_name.json"
      if ((DRY_RUN)); then
        printf 'Would copy %s to %s\n' "$skill_file" "$target/"
      else
        if [[ -L "$destination" ]]; then rm -- "$destination"; fi
        cp -- "$skill_file" "$target/"
        copied=$((copied + 1))
      fi
    done
  done
fi

printf '\nSkills found: %d (rule skills: %d)\nSkill copies installed: %d\nExisting skill folders replaced: %d\n' "$skill_count" "$rule_count" "$copied" "$replaced"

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
