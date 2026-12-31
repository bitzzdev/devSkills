#!/bin/sh
set -eu

if [ "$#" -ne 0 ]; then
    printf '%s\n' 'Usage: ./install.sh' >&2
    exit 2
fi

repo_dir=$(CDPATH= cd -P -- "$(dirname -- "$0")" && pwd)
codex_dir=${CODEX_HOME:-"$HOME/.codex"}
mkdir -p "$codex_dir/scripts"

install_file() (
    source=$1
    destination=$2
    if [ -L "$destination" ] || [ -d "$destination" ]; then
        printf 'Expected a regular destination file: %s\n' "$destination" >&2
        exit 1
    fi
    if [ -f "$destination" ]; then
        if cmp -s "$source" "$destination"; then exit 0; fi
        backup=$(mktemp "$destination.devskills-backup.XXXXXX")
        cp -p "$destination" "$backup"
        printf 'Backed up %s to %s\n' "$destination" "$backup"
    fi
    staged=$(mktemp "$destination.devskills-install.XXXXXX")
    trap 'rm -f -- "$staged"' 0
    cat "$source" > "$staged"
    mv -- "$staged" "$destination"
    printf 'Installed %s\n' "$destination"
)

install_config() (
    template="$repo_dir/config/config.toml"
    destination="$codex_dir/config.toml"
    if [ -L "$destination" ] || [ ! -f "$destination" ]; then
        install_file "$template" "$destination"
        exit
    fi
    if cmp -s "$template" "$destination"; then exit 0; fi

    work=$(mktemp -d)
    trap 'rm -rf -- "$work"' 0
    cp "$destination" "$work/original.toml"
    if ! node "$repo_dir/scripts/mergeCodexConfig.mjs" "$template" "$work/original.toml" > "$work/merged.toml"; then
        printf 'Config was left unchanged: %s\n' "$destination" >&2
        exit 1
    fi
    if [ -L "$destination" ] || ! cmp -s "$work/original.toml" "$destination"; then
        printf 'Config changed during installation. Rerun the installer: %s\n' "$destination" >&2
        exit 1
    fi
    install_file "$work/merged.toml" "$destination"
)

install_config
install_file "$repo_dir/rules/AGENTS.md" "$codex_dir/AGENTS.md"
install_file "$repo_dir/scripts/gitPostHook.mjs" "$codex_dir/scripts/gitPostHook.mjs"
install_file "$repo_dir/scripts/injectRules.mjs" "$codex_dir/scripts/injectRules.mjs"
install_file "$repo_dir/scripts/sequentialThinking.mjs" "$codex_dir/scripts/sequentialThinking.mjs"
install_file "$repo_dir/hooks/hooks.json" "$codex_dir/hooks.json"
install_file "$repo_dir/config/quiet.config.toml" "$codex_dir/quiet.config.toml"
