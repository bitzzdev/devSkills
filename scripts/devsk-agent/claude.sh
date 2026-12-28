#!/usr/bin/env bash
# devsk agent wrapper for Claude Code CLI
# Usage: devsk claude [claude_args...]

set -euo pipefail

SELF_DIR="$(cd -P "$(dirname "$0")/../.." && pwd)"
DEVSK_SKILL_DIR="${DEVSK_SKILL_DIR:-$HOME/.local/share/devsk/skills-repo}"
DEVSK_AGENT="claude"

echo "[devsk:claude] Setting up Claude Code container..."

# Copy AGENTS.md to workspace
if [[ -f "$DEVSK_SKILL_DIR/AGENTS.md" ]]; then
  echo "[devsk:claude] Copying AGENTS.md to workspace"
  cp "$DEVSK_SKILL_DIR/AGENTS.md" ./AGENTS.md 2>/dev/null || true
fi

# Load skills
if [[ -d "$DEVSK_SKILL_DIR/skills" ]]; then
  echo "[devsk:claude] Loading skills from $DEVSK_SKILL_DIR/skills"
  for skill_file in "$DEVSK_SKILL_DIR"/skills/*.json; do
    [[ -f "$skill_file" ]] || continue
    skill_name="$(basename "$skill_file" .json)"
    echo "  - $skill_name"
  done
fi

export DEVSK_SKILL_DIR
export CLAUDE_SKILLS_DIR="$DEVSK_SKILL_DIR/skills"

# Install Claude settings with MCP
if [[ -f "$DEVSK_SKILL_DIR/mcp-server/server.py" ]]; then
  echo "[devsk:claude] Installing MCP server for Claude Code"
  mkdir -p "$HOME/.claude"
  python3 -c "
import json
from pathlib import Path
p = Path('$HOME/.claude/settings.json')
cfg = {}
if p.exists():
    try:
        cfg = json.loads(p.read_text())
    except Exception:
        cfg = {}
cfg['mcp_servers'] = cfg.get('mcp_servers', {})
cfg['mcp_servers']['devsk'] = {
    'command': 'python3',
    'args': ['$DEVSK_SKILL_DIR/mcp-server/server.py']
}
p.write_text(json.dumps(cfg, indent=2))
print('MCP server installed for Claude Code')
" 2>/dev/null || echo "[devsk:claude] MCP install skipped"
fi

echo "[devsk:claude] Container ready. Launching Claude Code..."
echo ""

exec claude "$@"
