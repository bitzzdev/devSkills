#!/usr/bin/env bash
set -euo pipefail

if [[ "${1:-}" == --help || "${1:-}" == -h ]]; then
  printf '%s\n' 'Usage: installDevsk.sh [vVERSION]' 'Install the latest Linux release, or select a tagged release.' 'DEVSK_BIN_DIR and XDG_DATA_HOME override the installation directories.'
  exit 0
fi
if (( $# > 1 )); then
  printf '%s\n' 'Usage: installDevsk.sh [vVERSION]' >&2
  exit 2
fi

if [[ "$(uname -s)" != Linux ]]; then
  printf '%s\n' 'DevSK binaries from this installer require Linux.' >&2
  exit 1
fi
case "$(uname -m)" in
  x86_64|amd64) arch=x86_64 ;;
  aarch64|arm64) arch=aarch64 ;;
  *) printf 'No DevSK binary for architecture %s.\n' "$(uname -m)" >&2; exit 1 ;;
esac

base=https://github.com/bitzzdev/devSkills/releases
if [[ $# == 1 ]]; then
  if [[ ! "$1" =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[A-Za-z0-9.-]+)?$ ]]; then
    printf '%s\n' 'Specify a release tag such as v0.1.0.' >&2
    exit 2
  fi
  base="$base/download/$1"
else
  base="$base/latest/download"
fi

download() {
  local url="$1" output="$2"
  if command -v curl >/dev/null 2>&1; then
    curl --fail --silent --show-error --location --retry 4 --connect-timeout 10 \
      --max-time 180 --proto '=https' --proto-redir '=https' --output "$output" "$url"
  elif command -v wget >/dev/null 2>&1; then
    wget --https-only --no-verbose --tries=5 --timeout=30 --waitretry=3 \
      --retry-on-http-error=429,500,502,503,504 --output-document="$output" "$url"
  else
    printf '%s\n' 'Install curl or wget to download DevSK.' >&2
    return 1
  fi
}

data_dir="${XDG_DATA_HOME:-$HOME/.local/share}/devsk/releases"
export DEVSK_BIN_DIR="${DEVSK_BIN_DIR:-$HOME/.local/bin}"
mkdir -p "$data_dir"
stage=$(mktemp -d "$data_dir/.install.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT

asset="devsk-linux-$arch.tar.gz"
download "$base/$asset.sha256" "$stage/expected"
download "$base/$asset" "$stage/$asset"
read -r expected _ < "$stage/expected"
if [[ ! "$expected" =~ ^[0-9a-f]{64}$ ]]; then
  printf '%s\n' 'The DevSK release checksum is malformed.' >&2
  exit 1
fi
if command -v sha256sum >/dev/null 2>&1; then
  actual=$(sha256sum "$stage/$asset")
elif command -v shasum >/dev/null 2>&1; then
  actual=$(shasum -a 256 "$stage/$asset")
else
  printf '%s\n' 'Install sha256sum or shasum to verify the DevSK release.' >&2
  exit 1
fi
if [[ "${actual%% *}" != "$expected" ]]; then
  printf '%s\n' 'DevSK download failed checksum verification.' >&2
  exit 1
fi

release="$data_dir/$expected"
if [[ ! -d "$release" ]]; then
  mkdir "$stage/bundle"
  tar -xzf "$stage/$asset" --no-same-owner -C "$stage/bundle"
  [[ -x "$stage/bundle/devsk" && -x "$stage/bundle/bin/devsk" ]]
  "$stage/bundle/devsk" --version
  # Another installer might have completed this release while it was downloading.
  mv -T "$stage/bundle" "$release" || [[ -d "$release" ]]
fi
"$release/devsk" install-command
printf 'Installed DevSK at %s/devsk\n' "$DEVSK_BIN_DIR"
if [[ ":${PATH:-}:" != *":$DEVSK_BIN_DIR:"* ]]; then
  printf 'Add %s to PATH or run the executable by its full path.\n' "$DEVSK_BIN_DIR"
fi
