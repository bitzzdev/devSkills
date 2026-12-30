#!/bin/sh
set -eu
format=$1
rules=$2
[ -f "$rules" ] && [ -r "$rules" ] || exit 0
case $format in
    copilot)
        jq -c --rawfile rules "$rules" '
            if (.transformedPrompt | type) == "string" then
                {modifiedTransformedPrompt: ("FOLLOW THESE RULES\n\n" + $rules + "\n\n" + .transformedPrompt)}
            else {} end';;
    plain)
        printf 'FOLLOW THESE RULES\n\n'
        cat -- "$rules";;
esac
