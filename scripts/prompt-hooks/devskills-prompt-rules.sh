#!/bin/sh
set -eu

format=$1
fallback=$2
directory=$(pwd -P)
root=$(git rev-parse --show-toplevel 2>/dev/null) || root=$directory
rules=$fallback
while :; do
    if [ -f "$directory/AGENTS.md" ] && [ -r "$directory/AGENTS.md" ]; then
        rules=$directory/AGENTS.md
        break
    fi
    case $directory in "$root"|/) break;; "$root"/*) directory=${directory%/*};; *) break;; esac
done

if [ "$format" = copilot ]; then
    # Read the event from stdin and preserve the model-facing prompt as supplied.
    [ -r "$rules" ] || exit 0
    jq -c --rawfile rules "$rules" '
        if (.transformedPrompt | type) == "string" then
            {modifiedTransformedPrompt: ("FOLLOW THESE RULES\n\n" + $rules + "\n\n" + .transformedPrompt)}
        else {} end'
elif [ -r "$rules" ]; then
    printf 'FOLLOW THESE RULES\n\n'
    cat -- "$rules"
fi
