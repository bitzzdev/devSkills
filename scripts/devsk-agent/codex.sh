#!/usr/bin/env bash
# devsk agent wrapper for OpenCode Codex CLI
# Usage: devsk codex [codex_args...]

set -euo pipefail

SELF_DIR="$(cd -P "$(dirname "$0")/../.." && pwd)"
DEVSK_SKILL_DIR="${DEVSK_SKILL_DIR:-$HOME/.local/share/devsk/skills-repo}"
DEVSK_AGENT="codex"

echo "[devsk:codex] Setting up Codex container..."

# Copy AGENTS.md to workspace if it exists
if [[ -f "$DEVSK_SKILL_DIR/AGENTS.md" ]]; then
  echo "[devsk:codex] Copying AGENTS.md to workspace"
  cp "$DEVSK_SKILL_DIR/AGENTS.md" ./AGENTS.md 2>/dev/null || true
fi

# Load skills into Codex
if [[ -d "$DEVSK_SKILL_DIR/skills" ]]; then
  echo "[devsk:codex] Loading skills from $DEVSK_SKILL_DIR/skills"
  for skill_file in "$DEVSK_SKILL_DIR"/skills/*.json; do
    [[ -f "$skill_file" ]] || continue
    skill_name="$(basename "$skill_file" .json)"
    echo "  - $skill_name"
  done
fi

# Export skill path for Codex hooks
export DEVSK_SKILL_DIR
export CODEX_SKILLS_DIR="$DEVSK_SKILL_DIR/skills"

# Install Codex MCP config if server exists
if [[ -f "$DEVSK_SKILL_DIR/mcp-server/server.py" ]]; then
  echo "[devsk:codex] Installing MCP server for Codex"
  mkdir -p "$HOME/.codex"
  python3 -c "
import json, tomllib
from pathlib import Path
p = Path('$HOME/.codex/config.toml')
cfg = {}
if p.exists():
    try:
        raw = p.read_bytes()
        import re
        def repl(m):
            k = m.group(1)
            if not (k.startswith(b'\"') and k.endswith(b'\"')):
                return b'[projects.\"' + k + b'\"]'
            return m.group(0)
        fixed = re.sub(rb'\[projects\.([^\]]+)\]', repl, raw)
        cfg = tomllib.loads(fixed.decode())
    except Exception:
        cfg = {}
cfg['mcp_servers'] = cfg.get('mcp_servers', {})
cfg['mcp_servers']['devsk'] = {
    'command': 'python3',
    'args': ['$DEVSK_SKILL_DIR/mcp-server/server.py'],
    'startup_timeout_sec': 60
}
import tomli_w
p.write_text(tomli_w.dumps(cfg))
print('MCP server installed for Codex')
" 2>/dev/null || echo "[devsk:codex] MCP install skipped (tomli_w not available)"
fi

echo "[devsk:codex] Container ready. Launching Codex..."
echo ""

# Launch Codex
exec codex "$@"
