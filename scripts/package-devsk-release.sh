#!/usr/bin/env bash
set -euo pipefail

arch="${1:?Usage: package-devsk-release.sh ARCH BINARY OUTPUT_DIR}"
case "$arch" in x86_64|aarch64) ;; *) exit 2 ;; esac
binary="${2:?Expected path to the compiled DevSK binary}"
output="${3:?Expected output directory}"
root=$(cd -P "$(dirname "$0")/.." && pwd)
mkdir -p "$output"
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT

# Include the runtime scripts and skill catalog used by the compiled command.
git -C "$root" archive HEAD -- \
  AGENTS.md LICENSE README.md devsk install.sh prompt-context.json \
  cstate human-writing mcp-server rules scripts shell skills |
  tar -xf - -C "$stage"
mkdir -p "$stage/bin"
install -m 755 "$binary" "$stage/bin/devsk"

asset="devsk-linux-$arch.tar.gz"
tar -czf "$output/$asset" -C "$stage" .
(cd "$output" && sha256sum "$asset" > "$asset.sha256")
