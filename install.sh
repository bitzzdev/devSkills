#!/bin/sh
set -eu

# variables
codexDir="$HOME/.codex/"
repoDir=$(pwd)

# makes sure folders exist
mkdir -p "$(codexDir)" "$(codexDir)/scripts"

# copy/replace hooks
cp -r "$(pwd)/hooks/hooks.json" "$(codexDir)/hooks.json"

# copy/replace codex config.toml
cp -r "$(pwd)/config/config.toml"

# copy/replace codex AGENTS.md
cp -r "$(pwd)/config/config.toml" "$(codexDir)/config.toml"

# copy/replace codex hook script(s)
cp -r "$(pwd)/scripts/*.mjs" "$(codexDir)/scripts/*.mjs"
