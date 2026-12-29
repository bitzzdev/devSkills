#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "$0")/organization-remote.sh"
remote=""
providers=both
for argument in "$@"; do
    case "$argument" in
        --github-only) providers=github ;;
        --gitlab-only) providers=gitlab ;;
        --help) echo "Usage: $0 [REMOTE] [--github-only|--gitlab-only]"; exit 0 ;;
        -*) echo "Unknown option $argument" >&2; exit 2 ;;
        *) [[ -z "$remote" ]] || exit 2; remote="$argument" ;;
    esac
done

branch=$(git symbolic-ref --short HEAD)
if [[ "$branch" != dev ]]; then
    echo "Push changes from dev first. Use promote.sh for pre-prod or prod." >&2
    exit 3
fi
organization_project "${remote:-origin}"
publish_revision "$(git rev-parse HEAD)" "$branch"
