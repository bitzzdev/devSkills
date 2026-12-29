#!/usr/bin/env bash
# devsk agent wrapper for Aider CLI
# Usage: devsk aider [aider_args...]

set -euo pipefail

SELF_DIR="$(cd -P "$(dirname "$0")/../.." && pwd)"
DEVSK_SKILL_DIR="${DEVSK_SKILL_DIR:-$HOME/.local/share/devsk/skills-repo}"
DEVSK_AGENT="aider"

echo "[devsk:aider] Setting up Aider container..."

if [[ -f "$DEVSK_SKILL_DIR/AGENTS.md" ]]; then
  echo "[devsk:aider] Copying AGENTS.md to workspace"
  cp "$DEVSK_SKILL_DIR/AGENTS.md" ./AGENTS.md 2>/dev/null || true
fi

if [[ -d "$DEVSK_SKILL_DIR/skills" ]]; then
  echo "[devsk:aider] Loading skills from $DEVSK_SKILL_DIR/skills"
  for skill_file in "$DEVSK_SKILL_DIR"/skills/*.json; do
    [[ -f "$skill_file" ]] || continue
    skill_name="$(basename "$skill_file" .json)"
    echo "  - $skill_name"
  done
fi

export DEVSK_SKILL_DIR
export AIDER_SKILLS_DIR="$DEVSK_SKILL_DIR/skills"

echo "[devsk:aider] Container ready. Launching Aider..."
echo ""

exec aider "$@"
