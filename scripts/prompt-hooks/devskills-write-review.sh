#!/bin/sh
# scripts/prompt-hooks/devskills-write-review.sh
#
# PostToolUse hook: scans files written/edited via Write|Edit|apply_patch
# for writing-rule violations (em dashes, emojis) and reports them as
# additional context so the agent can fix them before continuing.
#
# Input: Codex hook event JSON on stdin.
# Output: JSON with hookSpecificOutput.additionalContext listing violations,
# or decision block if the file should not be committed as-is.
#
set -eu

input=$(cat)

file_path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // .tool_input.path // ""' 2>/dev/null || printf '')
content=$(printf '%s' "$input" | jq -r '.tool_input.content // .tool_input.string // ""' 2>/dev/null || printf '')
tool_name=$(printf '%s' "$input" | jq -r '.tool_name // ""' 2>/dev/null || printf '')

# Only act on file-write tools.
case "$tool_name" in
    Write|Edit|apply_patch) ;;
    *) exit 0 ;;
esac

[ -n "$file_path" ] || exit 0

# Read file from disk if content not provided (covers apply_patch partial edits).
if [ -z "$content" ] && [ -f "$file_path" ]; then
    content=$(cat "$file_path")
fi
[ -n "$content" ] || exit 0

violations=""

# Em dash — (U+2014). Hyphen - is allowed; em dash is not.
if printf '%s' "$content" | grep -q $'\xE2\x80\x94'; then
    violations="$violations
- em dash (—) found in $file_path — use a hyphen - or colon : instead"
fi

# Emoji: match common emoji Unicode ranges.
if printf '%s' "$content" | grep -qP '[\x{1F600}-\x{1F64F}\x{1F300}-\x{1F5FF}\x{1F680}-\x{1F6FF}\x{1F1E0}-\x{1F1FF}\x{2600}-\x{26FF}\x{2700}-\x{27BF}]' 2>/dev/null; then
    violations="$violations
- emoji found in $file_path — emojis are not allowed in project writing"
fi

if [ -z "$violations" ]; then
    exit 0
fi

# Report violations as additional context (non-blocking, advisory).
cat <<EOF
{
  "hookSpecificOutput": {
    "hookEventName": "PostToolUse",
    "additionalContext": "Writing rule violations detected:$violations\nFix these before continuing. Em dashes and emojis are not permitted."
  }
}
EOF
