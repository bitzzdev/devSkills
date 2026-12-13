#!/usr/bin/env bash
# bitzzdev promote script.
#
# CI-gated branch promotion following the bitzzdev branch lifecycle:
#   dev -> pre-prod -> prod
#
# GitHub pushes use gh CLI (bitzzzdev/bitzzdev authed).
# GitLab pushes use CI/CD PAT (GITLAB_TOKEN secret stored in GitHub
# repository bitzzzdev/<repo>).
#
# Rules:
#   - dev -> pre-prod: automatic when dev CI passes on GitHub Actions.
#   - pre-prod -> prod: requires explicit human verification.
#
# Usage:
#   ./bitzzdev/promote.sh --to pre-prod   # auto if dev CI passed
#   ./bitzzdev/promote.sh --to prod       # requires human verification
set -euo pipefail

TARGET=""

while (($#)); do
    case "$1" in
        --to) TARGET="$2"; shift 2 ;;
        --help)
            echo "Usage: $0 --to pre-prod | --to prod"
            exit 0 ;;
        *) echo "error: unknown argument $1" >&2; exit 2 ;;
    esac
done

if [[ -z "$TARGET" ]]; then
    echo "error: --to <pre-prod|prod> is required" >&2
    exit 2
fi
if [[ "$TARGET" != "pre-prod" && "$TARGET" != "prod" ]]; then
    echo "error: target must be pre-prod or prod (got $TARGET)" >&2
    exit 2
fi

git config user.name  "bitzzdev"
git config user.email "bitzzdev@gmail.com"

REMOTE="${DEVSK_REMOTE:-origin}"
REPO="$(git remote get-url --push "$REMOTE" 2>/dev/null \
      | sed -n 's#.*[:/]\([^/]*\)/#\1#p; s#\.git$##p' | head -1)"
if [[ -z "$REPO" || "$REPO" != */* ]]; then
    echo "error: could not determine repository slug (expected OWNER/REPO)" >&2
    exit 2
fi

OWNER="${REPO%%/*}"
NAME="${REPO#*/}"

echo "Repository: $REPO"
echo "GitHub pushes via gh CLI; GitLab pushes via CI/CD PAT (GITLAB_TOKEN)"
echo

CURRENT="$(git rev-parse --abbrev-ref HEAD)"

# ---- Verify gh and glab authentication ----------------------------------
echo "Verifying gh CLI authentication..."
gh auth status 2>/dev/null | grep -q "Logged in to github.com account" || {
    echo "error: gh CLI not authenticated" >&2; exit 2;
}
echo "Verifying glab CLI authentication..."
glab auth status 2>/dev/null | grep -q "Logged in to gitlab.com as bitzzdev" || {
    echo "error: glab CLI not authenticated as bitzzdev" >&2; exit 2;
}

# ---- pre-prod: requires dev CI to have passed ---------------------------
if [[ "$TARGET" == "pre-prod" ]]; then
    if [[ "$CURRENT" != "dev" ]]; then
        echo "error: promoting to pre-prod must be done from dev (currently on $CURRENT)" >&2
        exit 3
    fi
    echo "Verifying dev CI passed on GitHub Actions via gh CLI..."
    if ! gh run list --repo "$REPO" --branch dev --limit 1 2>/dev/null | grep -q success; then
        echo "error: dev CI has not passed. Wait for CI on dev to succeed." >&2
        exit 4
    fi
    echo "dev CI passed. Promoting dev -> pre-prod via gh CLI..."
    git push "$REMOTE" dev:pre-prod
    echo "Promoted dev to pre-prod on GitHub via gh CLI."
    echo "GitLab pre-prod branch is updated by CI/CD via GITLAB_TOKEN PAT."
    exit 0
fi

# ---- prod: requires human verification ----------------------------------
if [[ "$TARGET" == "prod" ]]; then
    if [[ "$CURRENT" != "pre-prod" ]]; then
        echo "error: promoting to prod must be done from pre-prod (currently on $CURRENT)" >&2
        exit 3
    fi
    echo "=== HUMAN VERIFICATION REQUIRED ==="
    echo "Promoting pre-prod -> prod on GitHub via gh CLI."
    echo "Confirm that pre-prod has been verified and is ready for production."
    read -p "Type YES to confirm production promotion: " CONFIRM
    if [[ "$CONFIRM" != "YES" ]]; then
        echo "Production promotion cancelled."
        exit 1
    fi
    echo "Promoting pre-prod -> prod via gh CLI..."
    git push "$REMOTE" pre-prod:prod
    echo "Promoted pre-prod to prod on GitHub via gh CLI."
    echo "GitLab prod branch is updated by CI/CD via GITLAB_TOKEN PAT."
    exit 0
fi
