#!/usr/bin/env bash
# devsk agent wrapper for Kilo CLI
# Usage: devsk kilo [kilo_args...]

set -euo pipefail

SELF_DIR="$(cd -P "$(dirname "$0")/../.." && pwd)"
DEVSK_SKILL_DIR="${DEVSK_SKILL_DIR:-$HOME/.local/share/devsk/skills-repo}"
DEVSK_AGENT="kilo"

echo "[devsk:kilo] Setting up Kilo container..."

if [[ -f "$DEVSK_SKILL_DIR/AGENTS.md" ]]; then
  echo "[devsk:kilo] Copying AGENTS.md to workspace"
  cp "$DEVSK_SKILL_DIR/AGENTS.md" ./AGENTS.md 2>/dev/null || true
fi

if [[ -d "$DEVSK_SKILL_DIR/skills" ]]; then
  echo "[devsk:kilo] Loading skills from $DEVSK_SKILL_DIR/skills"
  for skill_file in "$DEVSK_SKILL_DIR"/skills/*.json; do
    [[ -f "$skill_file" ]] || continue
    skill_name="$(basename "$skill_file" .json)"
    echo "  - $skill_name"
  done
fi

export DEVSK_SKILL_DIR
export KILO_SKILLS_DIR="$DEVSK_SKILL_DIR/skills"

echo "[devsk:kilo] Container ready. Launching Kilo..."
echo ""

exec kilo "$@"
