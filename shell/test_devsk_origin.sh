#!/usr/bin/env bash
set -euo pipefail
root="$(cd -P "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

origin="$tmp/alternate-origin.git"
publisher="$tmp/publisher"
holder="$tmp/local holder"
seed="$tmp/data/devsk/skills"
workspace="$tmp/workspace"
git init -q --bare --initial-branch=release "$origin"
git clone -q "$origin" "$publisher"
git -C "$publisher" config user.name Test
git -C "$publisher" config user.email test@example.com
mkdir -p "$publisher/agent-instructions" "$publisher/scripts"
printf 'fixture\n' > "$publisher/agent-instructions/AGENTS.md"
cp "$root/devsk" "$publisher/devsk"
cp "$root/scripts/workspace-commands.sh" "$publisher/scripts/"
cat > "$publisher/install.sh" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
root="$(cd -P "$(dirname "$0")" && pwd)"
[[ "$1" == --all ]]
mkdir -p "$2"
cp "$root/example.txt" "$2/installed.txt"
STUB
printf 'initial\n' > "$publisher/example.txt"
git -C "$publisher" add .
git -C "$publisher" commit -qm initial
git -C "$publisher" push -q origin release
git clone -q "$origin" "$holder"
git -C "$holder" branch -m skills-local

devsk_env=(env "HOME=$tmp" "CODEX_HOME=$tmp/.codex" "CLAUDE_CONFIG_DIR=$tmp/.claude" "XDG_DATA_HOME=$tmp/data" "DEVSK_BIN_DIR=$tmp/bin")
"${devsk_env[@]}" "$root/devsk" seed "$holder"
[[ "$(git -C "$seed" remote get-url origin)" == "$origin" ]]
[[ "$(git -C "$seed" symbolic-ref --short HEAD)" == skills-local ]]

printf 'latest\n' > "$publisher/example.txt"
git -C "$publisher" commit -qam newer
git -C "$publisher" push -q origin release

"${devsk_env[@]}" "$tmp/bin/devsk" fetch --dry-run
[[ "$(cat "$seed/example.txt")" == initial ]]
"${devsk_env[@]}" "$tmp/bin/devsk" init "$workspace"
[[ "$(cat "$workspace/installed.txt")" == latest ]]
[[ "$(git -C "$seed" remote get-url origin)" == "$origin" ]]
[[ "$(cat "$holder/example.txt")" == initial ]]

printf 'local edit\n' > "$seed/example.txt"
printf 'another remote update\n' > "$publisher/example.txt"
git -C "$publisher" commit -qam newest
git -C "$publisher" push -q origin release
"${devsk_env[@]}" "$tmp/bin/devsk" fetch
[[ "$(cat "$seed/example.txt")" == 'local edit' ]]
[[ "$(git -C "$seed" rev-parse refs/remotes/origin/release)" == "$(git -C "$publisher" rev-parse HEAD)" ]]
[[ "$(cat "$workspace/installed.txt")" == latest ]]
