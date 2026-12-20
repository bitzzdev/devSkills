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
case "$branch" in
    dev|pre-prod) ;;
    *) echo "Use dev or pre-prod for a development push." >&2; exit 3 ;;
esac
organization_project "${remote:-origin}"
publish_revision "$(git rev-parse HEAD)" "$branch"
