#!/usr/bin/env bash
# bitzzdev push script.
#
# Pushes the dev branch to GitHub using gh CLI (bitzzzdev/bitzzdev authed).
# GitLab pushes (dev and pre-prod) are handled by CI/CD via GITLAB_TOKEN PAT.
#
# Branch lifecycle: dev -> pre-prod -> prod
#   - dev: push with gh CLI to GitHub; GitLab updated by CI/CD PAT
#   - pre-prod: auto-promoted from dev when CI passes (via promote.sh)
#   - prod: requires explicit human verification (via promote.sh --to prod)
#
# Usage:
#   ./bitzzdev/push.sh [REMOTE]     # default remote: origin
set -euo pipefail

REMOTE="${1:-origin}"

# ---- Identity: commits use bitzzdev@gmail.com ---------------------------
git config user.name  "bitzzdev"
git config user.email "bitzzdev@gmail.com"

# ---- Verify gh CLI is authenticated as bitzzzdev or bitzzdev ------------
echo "Verifying gh CLI authentication..."
if ! gh auth status 2>/dev/null | grep -qE "Logged in to github.com account (bitzzzdev|bitzzdev)"; then
    echo "error: gh CLI is not authenticated as bitzzzdev or bitzzdev" >&2
    echo "Run: gh auth login --github-url https://github.com" >&2
    exit 2
fi
ACTIVE_ACCOUNT="$(gh api user --jq .login 2>/dev/null || echo unknown)"
echo "gh authenticated as: $ACTIVE_ACCOUNT"

# ---- Verify glab CLI is authenticated as bitzzdev -----------------------
echo "Verifying glab CLI authentication..."
if ! glab auth status 2>/dev/null | grep -q "Logged in to gitlab.com as bitzzdev"; then
    echo "error: glab CLI is not authenticated as bitzzdev" >&2
    echo "Run: glab auth login --hostname gitlab.com" >&2
    exit 2
fi

# ---- Resolve the repository slug ---------------------------------------
REPO="$(git remote get-url --push "$REMOTE" 2>/dev/null \
      | sed -n 's#.*[:/]\([^/]*\)/#\1#p; s#\.git$##p' | head -1)"
if [[ -z "$REPO" || "$REPO" != */* ]]; then
    echo "error: could not determine repository slug (expected OWNER/REPO)" >&2
    exit 2
fi

OWNER="${REPO%%/*}"
NAME="${REPO#*/}"

echo "Repository: $REPO"
echo "Primary remote ($REMOTE): push to GitHub via gh CLI ($ACTIVE_ACCOUNT)"
echo "Identity: bitzzdev <bitzzdev@gmail.com>"
echo "GitLab (gitlab.com/bitzzdev/$NAME): updated by CI/CD via GITLAB_TOKEN PAT"
echo "Branch lifecycle: dev -> pre-prod -> prod"
echo

# ---- Verify the working branch is dev -----------------------------------
CURRENT="$(git rev-parse --abbrev-ref HEAD)"
if [[ "$CURRENT" != "dev" ]]; then
    echo "error: must be on branch dev to push (currently on $CURRENT)" >&2
    echo "Switch to dev first: git checkout dev" >&2
    exit 3
fi

# ---- Push dev to GitHub using gh-authenticated git transport ------------
echo "Pushing dev to GitHub ($REMOTE)..."
git push "$REMOTE" dev:dev

echo ""
echo "dev pushed to GitHub via gh CLI."
echo "Watch CI on dev. When dev CI passes, run: ./bitzzdev/promote.sh --to pre-prod"
echo "GitLab dev branch is updated by CI/CD via GITLAB_TOKEN PAT."
echo "Promotion pre-prod -> prod requires human verification."
