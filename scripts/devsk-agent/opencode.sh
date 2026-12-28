#!/usr/bin/env bash
# devsk agent wrapper for OpenCode CLI
# Usage: devsk opencode [opencode_args...]

set -euo pipefail

SELF_DIR="$(cd -P "$(dirname "$0")/../.." && pwd)"
DEVSK_SKILL_DIR="${DEVSK_SKILL_DIR:-$HOME/.local/share/devsk/skills-repo}"
DEVSK_AGENT="opencode"

echo "[devsk:opencode] Setting up OpenCode container..."

if [[ -f "$DEVSK_SKILL_DIR/AGENTS.md" ]]; then
  echo "[devsk:opencode] Copying AGENTS.md to workspace"
  cp "$DEVSK_SKILL_DIR/AGENTS.md" ./AGENTS.md 2>/dev/null || true
fi

if [[ -d "$DEVSK_SKILL_DIR/skills" ]]; then
  echo "[devsk:opencode] Loading skills from $DEVSK_SKILL_DIR/skills"
  for skill_file in "$DEVSK_SKILL_DIR"/skills/*.json; do
    [[ -f "$skill_file" ]] || continue
    skill_name="$(basename "$skill_file" .json)"
    echo "  - $skill_name"
  done
fi

export DEVSK_SKILL_DIR
export OPENCODE_SKILLS_DIR="$DEVSK_SKILL_DIR/skills"

if [[ -f "$DEVSK_SKILL_DIR/mcp-server/server.py" ]]; then
  echo "[devsk:opencode] Installing MCP server for OpenCode"
  mkdir -p "$HOME/.opencode"
  python3 -c "
import json
from pathlib import Path
p = Path('$HOME/.opencode/config.json')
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
print('MCP server installed for OpenCode')
" 2>/dev/null || echo "[devsk:opencode] MCP install skipped"
fi

echo "[devsk:opencode] Container ready. Launching OpenCode..."
echo ""

exec opencode "$@"
