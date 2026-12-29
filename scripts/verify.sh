#!/bin/sh
set -eu
root=$(CDPATH= cd -P -- "$(dirname -- "$0")/.." && pwd)
case ${1:-} in
    --staged) set -- --cached;;
    --changed|"") set --;;
    *) echo 'Usage: sh scripts/verify.sh [--staged|--changed]' >&2; exit 2;;
esac
git -C "$root" diff "$@" --check
if git -C "$root" diff "$@" | awk '/^\+[^+]/{sub(/^\+/,""); print}' |
    grep -Eq 'github_pat_[A-Za-z0-9_]{20,}|\bgh[pousr]_[A-Za-z0-9_]{20,}|\bsk-[A-Za-z0-9_-]{20,}|\bAKIA[0-9A-Z]{16}\b|-----BEGIN [A-Z ]*PRIVATE KEY-----'; then
    echo 'Credential pattern detected in added lines.' >&2
    exit 1
fi
sh "$root/scripts/validate.sh"
