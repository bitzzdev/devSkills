#!/bin/sh
set -eu

provider=
if [ "$#" -eq 2 ] && [ "$1" = --provider ] && [ -n "$2" ]; then
    provider=$2
elif [ "$#" -ne 0 ]; then
    printf '%s\n' 'Usage: ./install.sh [--provider kilo|openrouter|groq|nvidia-nim|cloudflare]' >&2
    exit 2
fi

repo_dir=$(CDPATH='' cd -P -- "$(dirname -- "$0")" && pwd)
codex_dir=${CODEX_HOME:-"$HOME/.codex"}
mkdir -p "$codex_dir/scripts" "$codex_dir/agent-rules"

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
    if [ -L "$destination" ] || [ -d "$destination" ]; then
        install_file "$template" "$destination"
        exit
    fi
    if [ -z "$provider" ] && { [ ! -e "$destination" ] || cmp -s "$template" "$destination"; }; then
        install_file "$template" "$destination"
        exit
    fi

    work=$(mktemp -d)
    trap 'rm -rf -- "$work"' 0
    had_config=false
    if [ -f "$destination" ]; then
        cp "$destination" "$work/original.toml"
        had_config=true
    else
        : > "$work/original.toml"
    fi
    previous=
    if [ -f "$snapshot" ]; then previous=$snapshot; fi
    if ! node "$repo_dir/scripts/mergeCodexConfig.mjs" "$template" "$work/original.toml" "$previous" "$provider" > "$work/merged.toml"; then
        printf 'Config was left unchanged: %s\n' "$destination" >&2
        exit 1
    fi
    if [ -L "$destination" ] || { "$had_config" && ! cmp -s "$work/original.toml" "$destination"; } ||
        { ! "$had_config" && [ -e "$destination" ]; }; then
        printf 'Config changed during installation. Rerun the installer: %s\n' "$destination" >&2
        exit 1
    fi
    install_file "$work/merged.toml" "$destination"
)

snapshot="$codex_dir/.devskills-config.toml"
install_config
cp "$repo_dir/config/config.toml" "$snapshot"
install_file "$repo_dir/rules/AGENTS.md" "$codex_dir/AGENTS.md"
for rule_file in "$repo_dir"/rules/agent-rules/*.md; do
    install_file "$rule_file" "$codex_dir/agent-rules/${rule_file##*/}"
done
for skill_file in "$repo_dir"/skills/curated/*/SKILL.md; do
    skill_dir=${skill_file%/SKILL.md}
    skill_dir="$HOME/.agents/skills/${skill_dir##*/}"
    mkdir -p "$skill_dir"
    install_file "$skill_file" "$skill_dir/SKILL.md"
done
install_file "$repo_dir/scripts/rules.mjs" "$codex_dir/scripts/rules.mjs"
install_file "$repo_dir/scripts/gitPostHook.mjs" "$codex_dir/scripts/gitPostHook.mjs"
install_file "$repo_dir/hooks/hooks.json" "$codex_dir/hooks.json"
install_file "$repo_dir/scripts/devAct.mjs" "$codex_dir/scripts/devAct.mjs"

# Launchers so that `devact` works from sh and from Windows shells.
bin_dir=${DEVACT_BIN_DIR:-"$HOME/.local/bin"}
mkdir -p "$bin_dir"
launcher=$(mktemp)
printf '#!/bin/sh\nexec node "%s" "$@"\n' "$codex_dir/scripts/devAct.mjs" > "$launcher"
install_file "$launcher" "$bin_dir/devact"
chmod 755 "$bin_dir/devact"
case $(uname -s) in
    MINGW* | MSYS* | CYGWIN*)
        printf '@node "%s" %%*\r\n' "$(cygpath -w "$codex_dir/scripts/devAct.mjs")" > "$launcher"
        install_file "$launcher" "$bin_dir/devact.cmd"
        ;;
esac
rm -f -- "$launcher"
case ":$PATH:" in
    *":$bin_dir:"*) ;;
    *) printf 'Add %s to PATH to run devact by name\n' "$bin_dir" >&2 ;;
esac

obsolete="$codex_dir/scripts/sequentialThinking.mjs"
if [ -f "$obsolete" ]; then
    mv -- "$obsolete" "$obsolete.devskills-backup"
    printf 'Retired %s\n' "$obsolete"
fi
