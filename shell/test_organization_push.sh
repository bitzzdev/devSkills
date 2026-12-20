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
  api) printf '%s\n' true ;;
esac
STUB
cat > "$tmp/glab" <<'STUB'
#!/usr/bin/env bash
case "$1" in
  auth) exit 0 ;;
  api) printf '%s\n' '{"namespace":{"kind":"group","full_path":"bitzzdev"},"permissions":{"group_access":{"access_level":40}}}' ;;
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
  ls-remote) printf '%s\t%s\n' "$PUSH_TEST_SHA" "$3" ;;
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
