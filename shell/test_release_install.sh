#!/usr/bin/env bash
set -euo pipefail

root=$(cd -P "$(dirname "$0")/.." && pwd)
arch="${1:?Expected release architecture}"
export TEST_ASSETS
TEST_ASSETS=$(cd -P "${2:?Expected release artifact directory}" && pwd)
test_dir=$(mktemp -d)
trap 'rm -rf -- "$test_dir"' EXIT

# Keep the test path free of Cargo and choose the downloader explicitly.
tools="$test_dir/tools"
mkdir "$tools"
for command in bash uname mkdir mktemp rm sha256sum tar gzip mv grep chmod dirname cp git python3; do
  ln -s "$(command -v "$command")" "$tools/$command"
done
cat > "$test_dir/download" <<'STUB'
#!/bin/bash
set -eu
output=
url=
while (( $# )); do
  case "$1" in
    --output) output="$2"; shift ;;
    --output-document=*) output="${1#*=}" ;;
    https://*) url="$1" ;;
  esac
  shift
done
case "$url" in
  https://github.com/bitzzdev/devSkills/releases/latest/download/devsk-linux-*|https://github.com/bitzzdev/devSkills/releases/download/v0.1.0/devsk-linux-*) ;;
  *) echo "Unexpected release asset URL" >&2; exit 1 ;;
esac
case "${BAD_SUM:-}" in
  yes) if [[ "$url" == *.sha256 ]]; then printf '%064d  archive\n' 0 > "$output"; exit 0; fi ;;
esac
cp "$TEST_ASSETS/${url##*/}" "$output"
STUB
chmod +x "$test_dir/download"

for client in curl wget; do
  ln -s "$test_dir/download" "$tools/$client"
  bin_dir="$test_dir/$client-bin"
  data_dir="$test_dir/$client-data"
  user_dir="$test_dir/$client-home"
  mkdir "$user_dir"
  version=()
  if [[ "$client" == wget ]]; then version=(v0.1.0); fi
  env -u DEVSK_ROOT -u DEVSK_NATIVE_BINARY PATH="$tools" HOME="$user_dir" \
    XDG_DATA_HOME="$data_dir" DEVSK_BIN_DIR="$bin_dir" \
    bash "$root/installDevsk.sh" "${version[@]}"
  "$bin_dir/devsk" --version | grep -q '^devsk '
  skills=$(env HOME="$user_dir" XDG_DATA_HOME="$data_dir" "$bin_dir/devsk" skills)
  grep -q '^criticalThinking:' <<< "$skills"
  native=("$data_dir"/devsk/releases/*/bin/devsk)
  test "${#native[@]}" = 1
  skills=$(env -u DEVSK_ROOT HOME="$user_dir" XDG_DATA_HOME="$data_dir" "${native[0]}" skills)
  grep -q '^criticalThinking:' <<< "$skills"
  (cd "$user_dir" && git init -q && "$bin_dir/devsk" verify --changed)
  rm "$tools/$client"
done

ln -s "$test_dir/download" "$tools/curl"
if env -u DEVSK_ROOT PATH="$tools" HOME="$test_dir" DEVSK_BIN_DIR="$test_dir/bad-bin" \
  XDG_DATA_HOME="$test_dir/bad-data" BAD_SUM=yes bash "$root/installDevsk.sh"; then
  printf '%s\n' 'Expected checksum mismatch to reject the install.' >&2
  exit 1
fi
test ! -e "$test_dir/bad-bin/devsk"
test -f "$TEST_ASSETS/devsk-linux-$arch.tar.gz"
