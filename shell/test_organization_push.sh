#!/usr/bin/env bash
set -euo pipefail
root="$(cd -P "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export PUSH_TEST_LOG="$tmp/push.log"
export PUSH_TEST_SHA=1111111111111111111111111111111111111111
cat > "$tmp/gh" <<'STUB'
#!/usr/bin/env bash
case "$1" in
  auth) exit 0 ;;
  api) printf '%s\n' "${4#repos/}" ;;
esac
STUB
cat > "$tmp/glab" <<'STUB'
#!/usr/bin/env bash
case "$1" in
  auth) exit 0 ;;
  api)
    project="${4#projects/}"
    project="${project//%2F//}"
    printf '{"path_with_namespace":"%s","namespace":{"kind":"group","full_path":"%s"},"permissions":{"group_access":{"access_level":40}}}\n' "$project" "${project%/*}"
    ;;
esac
STUB
cat > "$tmp/git" <<'STUB'
#!/usr/bin/env bash
while [[ "$1" == "-c" ]]; do shift 2; done
case "$1" in
  remote) printf '%s\n' "$PUSH_TEST_REMOTE" ;;
  symbolic-ref) printf '%s\n' dev ;;
  rev-parse) printf '%s\n' "$PUSH_TEST_SHA" ;;
  push) printf '%s\n' "$*" >> "$PUSH_TEST_LOG" ;;
  ls-remote) printf '%s\t%s\n' "$PUSH_TEST_SHA" "${@: -1}" ;;
  config)
    if [[ "${@: -1}" == devsk.gitlabProject && -n "${PUSH_TEST_GITLAB_MAPPING:-}" ]]; then
      printf '%s\n' "$PUSH_TEST_GITLAB_MAPPING"
    else
      exit 1
    fi
    ;;
  cat-file) exit 0 ;;
  merge-base) [[ "${PUSH_TEST_UNRELATED:-0}" == 0 ]] ;;
  *) exit 2 ;;
esac
STUB
chmod +x "$tmp/git" "$tmp/gh" "$tmp/glab"
export PATH="$tmp:$PATH"

PUSH_TEST_REMOTE=https://github.com/bitzzdev/example.git "$root/bitzzdev/push.sh"
grep -Fxq "push https://github.com/bitzzdev/example.git $PUSH_TEST_SHA:refs/heads/dev" "$PUSH_TEST_LOG"
grep -Fxq "push https://gitlab.com/bitzzdev/example.git $PUSH_TEST_SHA:refs/heads/dev" "$PUSH_TEST_LOG"

: > "$PUSH_TEST_LOG"
PUSH_TEST_REMOTE=https://github.com/bitzzdev/devSkills.git "$root/bitzzdev/push.sh"
grep -Fxq "push https://github.com/bitzzdev/devSkills.git $PUSH_TEST_SHA:refs/heads/dev" "$PUSH_TEST_LOG"
if grep -q gitlab "$PUSH_TEST_LOG"; then exit 1; fi

: > "$PUSH_TEST_LOG"
if PUSH_TEST_REMOTE=https://github.com/other/example.git "$root/bitzzdev/push.sh"; then exit 1; fi
[[ ! -s "$PUSH_TEST_LOG" ]]

: > "$PUSH_TEST_LOG"
PUSH_TEST_REMOTE=https://github.com/bitzzdev/example.git \
    PUSH_TEST_GITLAB_MAPPING=bitzzdev/tools/example-mirror \
    "$root/bitzzdev/push.sh"
grep -Fxq "push https://gitlab.com/bitzzdev/tools/example-mirror.git $PUSH_TEST_SHA:refs/heads/dev" "$PUSH_TEST_LOG"

: > "$PUSH_TEST_LOG"
if PUSH_TEST_REMOTE=https://github.com/bitzzdev/example.git PUSH_TEST_UNRELATED=1 "$root/bitzzdev/push.sh"; then exit 1; fi
if grep -Eq '^push https://' "$PUSH_TEST_LOG"; then exit 1; fi
