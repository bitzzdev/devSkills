# Shared destination and authentication checks for the personal Git commands.
organization_project() {
    local remote="$1" url slug source_path
    url=$(git remote get-url --push "$remote") || return
    if [[ ! "$url" =~ ^(https://|ssh://git@|git@)(github\.com|gitlab\.com)[:/]bitzzdev/(([a-zA-Z0-9_][a-zA-Z0-9._-]*/)*[a-zA-Z0-9_][a-zA-Z0-9._-]*)$ ]]; then
        echo "Remote $remote must point to a bitzzdev organization project on GitHub or GitLab." >&2
        return 2
    fi
    source_host="${BASH_REMATCH[2]}"
    source_path="${BASH_REMATCH[3]%.git}"
    slug="${source_path##*/}"
    if [[ "$source_host" == github.com && "$source_path" == */* ]]; then
        echo "GitHub organization remotes must identify a single repository." >&2
        return 2
    fi
    if [[ ! "$slug" =~ ^[a-zA-Z0-9_][a-zA-Z0-9._-]*$ ]]; then
        echo "Remote $remote has an invalid project slug." >&2
        return 2
    fi
    project="bitzzdev/$slug"
    github_mapping=$(git config --local --get devsk.githubProject || :)
    gitlab_mapping=$(git config --local --get devsk.gitlabProject || :)
    github_project="${github_mapping:-$project}"
    gitlab_project="${gitlab_mapping:-$project}"
    if [[ "$source_host" == gitlab.com && -z "$gitlab_mapping" ]]; then
        gitlab_project="bitzzdev/$source_path"
    fi
    if [[ ! "$github_project" =~ ^bitzzdev/[a-zA-Z0-9_][a-zA-Z0-9._-]*$ ||
          ! "$gitlab_project" =~ ^bitzzdev/([a-zA-Z0-9_][a-zA-Z0-9._-]*/)*[a-zA-Z0-9_][a-zA-Z0-9._-]*$ ]]; then
        echo "Project mappings must stay under bitzzdev on both providers." >&2
        return 2
    fi
    if [[ "$(printf %s "$project" | tr "[:upper:]" "[:lower:]")" == "bitzzdev/devskills" ]]; then
        if [[ "$providers" == gitlab || "$github_project" != "$project" ]]; then
            echo "devSkills publishes only to its GitHub repository." >&2
            return 2
        fi
        providers=github
    fi
}

check_github() {
    local full_name
    gh auth status --hostname github.com >/dev/null 2>&1 || return
    full_name=$(gh api --hostname github.com "repos/$github_project" \
        --jq 'select(.owner.type == "Organization" and .owner.login == "bitzzdev" and .permissions.push) | .full_name') || return
    [[ "$(printf %s "$full_name" | tr "[:upper:]" "[:lower:]")" ==        "$(printf %s "$github_project" | tr "[:upper:]" "[:lower:]")" ]]
}

check_gitlab() {
    local payload
    if ! glab auth git-credential --help >/dev/null 2>&1; then
        echo "Install a glab version that supports auth git-credential." >&2
        return 2
    fi
    glab auth status --hostname gitlab.com >/dev/null 2>&1 || return
    payload=$(glab api --hostname gitlab.com "projects/${gitlab_project//\//%2F}") || return
    python3 -c 'import json, sys
project = json.load(sys.stdin)
namespace = project["namespace"]
allowed = (
    namespace["kind"] == "group"
    and namespace["full_path"].split("/")[0] == "bitzzdev"
    and project["path_with_namespace"] == sys.argv[1]
)
access = project.get("permissions") or {}
writable = any((access.get(key) or {}).get("access_level", 0) >= 30 for key in ("project_access", "group_access"))
sys.exit(not (allowed and writable))' "$gitlab_project" <<< "$payload"
}

github_git() {
    GIT_TERMINAL_PROMPT=0 git -c credential.helper= \
        -c credential.https://github.com.helper= \
        -c 'credential.https://github.com.helper=!gh auth git-credential' "$@"
}

gitlab_git() {
    GIT_TERMINAL_PROMPT=0 git -c credential.helper= \
        -c credential.https://gitlab.com.helper= \
        -c 'credential.https://gitlab.com.helper=!glab auth git-credential' "$@"
}

confirm_counterpart() {
    local client="$1" url="$2" sha="$3" ref="$4" refs tip
    refs=$("$client" ls-remote "$url" HEAD "$ref") || return
    tip=$(printf '%s\n' "$refs" | awk -v ref="$ref" '$2 == ref { print $1 }')
    if [[ -z "$tip" ]]; then
        tip=$(printf '%s\n' "$refs" | awk '$2 == "HEAD" { print $1 }')
    fi
    if [[ "$tip" =~ ^[0-9a-f]{40,64}$ ]]; then
        if ! git cat-file -e "$tip^{commit}" 2>/dev/null; then
            "$client" fetch --no-tags --no-write-fetch-head "$url" "$tip" || return
        fi
        if git merge-base "$sha" "$tip" >/dev/null; then
            return
        fi
    fi
    echo "Could not confirm a shared history with $url. Set a local project mapping after verifying the counterpart." >&2
    return 2
}

publish_revision() {
    local sha="$1" branch="$2" ref="refs/heads/$2"
    local github_url="https://github.com/$github_project.git" gitlab_url="https://gitlab.com/$gitlab_project.git"
    if [[ "$providers" != gitlab ]]; then
        if ! check_github; then
            echo "GitHub organization write access could not be verified for $github_project." >&2
            return 2
        fi
        if [[ "$source_host" != github.com && -z "$github_mapping" ]]; then
            confirm_counterpart github_git "$github_url" "$sha" "$ref"
        fi
        github_git push --dry-run "$github_url" "$sha:$ref"
    fi
    if [[ "$providers" != github ]]; then
        if ! check_gitlab; then
            echo "GitLab group write access could not be verified for $gitlab_project." >&2
            return 2
        fi
        if [[ "$source_host" != gitlab.com && -z "$gitlab_mapping" ]]; then
            confirm_counterpart gitlab_git "$gitlab_url" "$sha" "$ref"
        fi
        gitlab_git push --dry-run "$gitlab_url" "$sha:$ref"
    fi
    if [[ "$providers" != gitlab ]]; then
        github_git push "$github_url" "$sha:$ref"
        [[ "$(github_git ls-remote "$github_url" "$ref")" == "$sha"$'\t'"$ref" ]]
        printf 'Verified %s at %s on %s\n' "$branch" "$sha" "$github_url"
    fi
    if [[ "$providers" != github ]]; then
        gitlab_git push "$gitlab_url" "$sha:$ref"
        [[ "$(gitlab_git ls-remote "$gitlab_url" "$ref")" == "$sha"$'\t'"$ref" ]]
        printf 'Verified %s at %s on %s\n' "$branch" "$sha" "$gitlab_url"
    fi
}
