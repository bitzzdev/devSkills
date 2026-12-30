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

auth=$(mktemp -d)
trap 'rm -rf -- "$auth"' 0
NO_COLOR=1 GH_PROMPT_DISABLED=1 gh auth status --hostname github.com </dev/null > "$auth/github" 2>&1 &
github_pid=$!
NO_COLOR=1 GLAB_NO_PROMPT=1 glab auth status --hostname gitlab.com </dev/null > "$auth/gitlab" 2>&1 &
gitlab_pid=$!
(sleep 4; kill "$github_pid" "$gitlab_pid" 2>/dev/null || :) </dev/null >/dev/null 2>&1 &
timer=$!
wait "$github_pid" 2>/dev/null || :
wait "$gitlab_pid" 2>/dev/null || :
kill "$timer" 2>/dev/null || :
wait "$timer" 2>/dev/null || :

github=$(awk '
    /Logged in to github\.com account / { sub(/^.*Logged in to github\.com account /, ""); candidate=$1; next }
    /Active account: true/ && candidate { print candidate; exit }
    /Active account: false|Failed to log in/ { candidate=""; next }
    /Logged in to github\.com as / { sub(/^.*Logged in to github\.com as /, ""); print $1; exit }
' "$auth/github")
gitlab=$(awk '/Logged in to gitlab\.com as / { sub(/^.*Logged in to gitlab\.com as /, ""); print $1; exit }' "$auth/gitlab")
case $github in *[!a-zA-Z0-9_-]*) github=;; esac
case $gitlab in *[!a-zA-Z0-9_.-]*) gitlab=;; esac
personal=$(dirname -- "$0")/bitzzdev.md
extra=$(
    printf '\n\nCLI authentication: gh=%s, glab=%s.' "${github:-unverified}" "${gitlab:-unverified}"
    for account in "$github" "$gitlab"; do
        case $(printf '%s' "$account" | tr '[:upper:]' '[:lower:]') in
            bitzzdev|bitzzzdev|devlovescs)
                if [ -s "$personal" ]; then printf '\n\n'; cat -- "$personal"; fi
                break;;
        esac
    done
)

if [ "$format" = copilot ]; then
    # Read the event from stdin and preserve the model-facing prompt as supplied.
    [ -r "$rules" ] || exit 0
    jq -c --rawfile rules "$rules" --arg extra "$extra" '
        if (.transformedPrompt | type) == "string" then
            {modifiedTransformedPrompt: ("FOLLOW THESE RULES\n\n" + $rules + $extra + "\n\n" + .transformedPrompt)}
        else {} end'
elif [ -r "$rules" ]; then
    printf 'FOLLOW THESE RULES\n\n'
    cat -- "$rules"
    printf '%s\n' "$extra"
fi
