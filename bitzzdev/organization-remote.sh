# Shared destination and authentication checks for the personal Git commands.
organization_project() {
    local remote="$1" url
    url=$(git remote get-url --push "$remote")
    if [[ ! "$url" =~ ^(https://|ssh://git@|git@)(github\.com|gitlab\.com)[:/]bitzzdev/([a-zA-Z0-9._-]+)$ ]]; then
        echo "Remote $remote must point to a bitzzdev organization project on GitHub or GitLab." >&2
        return 2
    fi
    project="bitzzdev/${BASH_REMATCH[3]%.git}"
    [[ "${project#*/}" != "" && "${project#*/}" != "." && "${project#*/}" != ".." ]]
    if [[ "$(printf %s "$project" | tr "[:upper:]" "[:lower:]")" == "bitzzdev/devskills" ]]; then
        if [[ "$providers" == gitlab ]]; then
            echo "devSkills publishes to GitHub only." >&2
            return 2
        fi
        providers=github
    fi
}

check_github() {
    gh auth status --hostname github.com >/dev/null 2>&1 || return
    gh api --hostname github.com "repos/$project" \
        --jq '.owner.type == "Organization" and .owner.login == "bitzzdev" and .permissions.push' |
        grep -qx true
}

check_gitlab() {
    glab auth status --hostname gitlab.com >/dev/null 2>&1 || return
    glab api --hostname gitlab.com "projects/${project/\//%2F}" |
        python3 -c 'import json, sys
project = json.load(sys.stdin)
allowed = project["namespace"]["kind"] == "group" and project["namespace"]["full_path"] == "bitzzdev"
access = project.get("permissions") or {}
writable = any((access.get(key) or {}).get("access_level", 0) >= 30 for key in ("project_access", "group_access"))
sys.exit(not (allowed and writable))'
}

github_git() {
    GIT_TERMINAL_PROMPT=0 git -c credential.helper= \
        -c 'credential.helper=!gh auth git-credential' "$@"
}

publish_revision() {
    local sha="$1" branch="$2" ref="refs/heads/$2"
    if [[ "$providers" != gitlab ]]; then
        if ! check_github; then
            echo "GitHub organization write access could not be verified for $project." >&2
            return 2
        fi
        github_git push --dry-run "https://github.com/$project.git" "$sha:$ref"
    fi
    if [[ "$providers" != github ]]; then
        if ! check_gitlab; then
            echo "GitLab group write access could not be verified for $project." >&2
            return 2
        fi
        GIT_TERMINAL_PROMPT=0 git push --dry-run "https://gitlab.com/$project.git" "$sha:$ref"
    fi
    if [[ "$providers" != gitlab ]]; then
        github_git push "https://github.com/$project.git" "$sha:$ref"
        github_git ls-remote "https://github.com/$project.git" "$ref" | grep -q "^$sha[[:space:]]"
    fi
    if [[ "$providers" != github ]]; then
        GIT_TERMINAL_PROMPT=0 git push "https://gitlab.com/$project.git" "$sha:$ref"
        GIT_TERMINAL_PROMPT=0 git ls-remote "https://gitlab.com/$project.git" "$ref" | grep -q "^$sha[[:space:]]"
    fi
    printf 'Verified %s at %s (%s)\n' "$branch" "$sha" "$providers"
}
