#!/bin/sh
set -eu

# Yolo mode: bypass all CI guard restrictions when DEVSKILLS_YOLO=1
if [ "${DEVSKILLS_YOLO:-0}" = "1" ]; then
    exit 0
fi

directory=$(dirname -- "$0")
command=$(jq -r '.tool_input.command // "" | strings' 2>/dev/null) || exit 0
patterns=$(paste -sd '|' "$directory/ci-command-patterns.txt")
prefix='(^|[;&|()])[ ]*((command|exec|env|sudo)[ ]+|[a-z_][a-z0-9_]*=[^ ;&|()]+[ ]+)*([^ ;&|()]*[/])?'
if printf '%s\n' "$command" | tr '\\\t' '/ ' | grep -Eiq "${prefix}($patterns)([ ;&|()]|$)"; then
    printf 'Local build, test, or dependency installation blocked. Use the project CI runner.\n\nFOLLOW THESE RULES\n\n' >&2
    cat -- "$1" >&2
    exit 2
fi
