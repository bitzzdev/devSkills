#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "$0")/organization-remote.sh"
target=""
providers=both
while (($#)); do
    case "$1" in
        --to) target="${2:?Expected a branch after --to}"; shift ;;
        --github-only) providers=github ;;
        --gitlab-only) providers=gitlab ;;
        --help) echo "Usage: $0 --to pre-prod|prod [--github-only|--gitlab-only]"; exit 0 ;;
        *) echo "Unknown option $1" >&2; exit 2 ;;
    esac
    shift
done

current=$(git symbolic-ref --short HEAD)
sha=$(git rev-parse HEAD)
organization_project "${DEVSK_REMOTE:-origin}"
case "$current:$target" in
    dev:pre-prod)
        check_github
        passed=$(gh run list --repo "github.com/$github_project" --branch dev --event push --commit "$sha" \
            --workflow "${DEVSK_VALIDATION_WORKFLOW:-validate.yml}" --limit 1 \
            --json conclusion --jq '.[0].conclusion')
        [[ "$passed" == success ]] || { echo "Required dev CI has not passed for $sha." >&2; exit 4; }
        ;;
    pre-prod:prod)
        read -r -p "Verify pre-prod revision $sha and type YES to promote it to prod: " confirmation </dev/tty
        [[ "$confirmation" == YES ]] || exit 1
        ;;
    *) echo "Promote dev to pre-prod or pre-prod to prod." >&2; exit 3 ;;
esac
publish_revision "$sha" "$target"
