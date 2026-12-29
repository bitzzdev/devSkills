# Sourced by the POSIX installer.
usage() {
    printf '%s\n' 'Usage: sh install.sh [--agent NAME] [--workspace PATH] [--global-only] [--dry-run]' \
      '       [--no-personal] [--no-prompt-hooks] [--retire-legacy] [--list-workspaces | --forget-workspace PATH]'
}
die() { printf '%s\n' "$*" >&2; exit 1; }
absolute() {
    case $1 in /*) printf '%s\n' "$1";; *) printf '%s\n' "$2";; esac
}
config=$(absolute "${XDG_CONFIG_HOME:-}" "$HOME/.config")
codex=$(absolute "${CODEX_HOME:-}" "$HOME/.codex")
claude=$(absolute "${CLAUDE_CONFIG_DIR:-}" "$HOME/.claude")
pi=$(absolute "${PI_CODING_AGENT_DIR:-}" "$HOME/.pi/agent")
gemini=$(absolute "${GEMINI_CLI_HOME:-}" "$HOME")/.gemini
copilot=$(absolute "${COPILOT_HOME:-}" "$HOME/.copilot")
registry=$config/agent-skills/workspaces
dry=0 personal=1 global_only=0 retire=0 prompt_hooks=1 target= selection= action=
while [ "$#" -gt 0 ]; do
    case $1 in
        --agent)
            [ "$#" -gt 1 ] || die "Expected an agent name."
            awk -F '|' -v name="$2" '$1==name {found=1} END {exit !found}' "$root/rules/targets.tsv" ||
                die "Unknown agent: $2"
            selection="$selection $2"
            shift;;
        --workspace|--all|--everything|--target)
            case ${2:-} in ""|--*) target=$PWD;; *) target=$2; shift;; esac;;
        --registry) [ "$#" -gt 1 ] || die "Expected a registry path."; registry=$2; shift;;
        --forget-workspace|--forget) [ "$#" -gt 1 ] || die "Expected a workspace path."; action=forget; target=$2; shift;;
        --list-workspaces|--list) action=list;;
        --global-only) global_only=1;;
        --refresh-registered) ;;
        --personal) personal=1;;
        --no-personal) personal=0;;
        --no-prompt-hooks) prompt_hooks=0;;
        --retire-legacy) retire=1;;
        --dry-run) dry=1;;
        --help|-h) usage; exit 0;;
        *) usage >&2; die "Unknown option: $1";;
    esac
    shift
done
case $target in ""|/*) ;; *) target=$PWD/$target;; esac
case $target in *'
'*) die 'Workspace paths must be a single line.';; esac
[ ! -L "$registry" ] || die "Refusing to modify symlink: $registry"
if [ "$action" = list ]; then
    if [ -f "$registry" ]; then cat "$registry"; fi
    exit 0
fi
tmp=$(mktemp -d "${TMPDIR:-/tmp}/devskills-install.XXXXXXXX")
trap 'rm -rf -- "$tmp"' 0
trap 'exit 1' 1 2 15
begin='<!-- BEGIN SHARED SKILLS INSTRUCTIONS -->'
end='<!-- END SHARED SKILLS INSTRUCTIONS -->'

write_file() (
    destination=$1 input=$2
    [ ! -L "$destination" ] || die "Refusing to modify symlink: $destination"
    [ ! -d "$destination" ] || die "Expected a file at $destination"
    if [ -f "$destination" ] && cmp -s "$destination" "$input"; then exit 0; fi
    if [ "$dry" -eq 1 ]; then printf 'would-write: %s\n' "$destination"; exit 0; fi
    directory=$(dirname -- "$destination")
    mkdir -p "$directory"
    staged=$(mktemp "$directory/.devskills.XXXXXXXX")
    trap 'rm -f -- "$staged"' 0
    if [ -f "$destination" ]; then cp -p "$destination" "$staged"; fi
    cat "$input" > "$staged"
    mv -f -- "$staged" "$destination"
    printf 'write: %s\n' "$destination"
)

: > "$tmp/registered"
if [ -f "$registry" ]; then
    cat "$registry" > "$tmp/registered"
elif [ -f "$config/agent-skills/workspaces.json" ] && command -v jq >/dev/null 2>&1; then
    jq -r '.workspaces[] | select(type == "string" and startswith("/") and (contains("\n") | not))' \
        "$config/agent-skills/workspaces.json" > "$tmp/registered"
fi
if [ "$action" = forget ]; then
    WORKSPACE="$target" awk '$0 != ENVIRON["WORKSPACE"]' "$tmp/registered" > "$tmp/workspaces"
    write_file "$registry" "$tmp/workspaces"
    exit 0
fi

{
    printf '%s\n' "$begin"
    cat "$root/rules/AGENTS.md"
    if [ "$personal" -eq 1 ]; then printf '\n'; cat "$root/rules/bitzzdev.md"; fi
    printf '%s\n' "$end"
} > "$tmp/section"

install_rule() (
    path=$1 format=${2:-}
    [ ! -L "$path" ] || die "Refusing to modify symlink: $path"
    old=/dev/null
    if [ -e "$path" ]; then [ -f "$path" ] || die "Expected a file at $path"; old=$path; fi
    RULE_SECTION="$tmp/section" RULE_BEGIN="$begin" RULE_END="$end" RULE_FORMAT="$format" awk '
      function emit( line) {
        while ((getline line < ENVIRON["RULE_SECTION"]) > 0) print line
        close(ENVIRON["RULE_SECTION"])
      }
      function frontmatter() {
        if (ENVIRON["RULE_FORMAT"] == "cursor") print "---\ndescription: Shared agent rules\nalwaysApply: true\n---\n"
        if (ENVIRON["RULE_FORMAT"] == "kiro") print "---\ninclusion: always\n---\n"
      }
      NR == 1 { if ($0 != "---" && $0 != "---\r") frontmatter() }
      $0 == ENVIRON["RULE_BEGIN"] || $0 == ENVIRON["RULE_BEGIN"] "\r" {
        if (++start != 1 || finish) exit 2
        emit(); inside=1; next
      }
      $0 == ENVIRON["RULE_END"] || $0 == ENVIRON["RULE_END"] "\r" {
        if (!inside || ++finish != 1) exit 2
        inside=0; next
      }
      !inside { print }
      END {
        if (inside || start != finish) exit 2
        if (!start) { if (NR) print ""; else frontmatter(); emit() }
      }
    ' "$old" > "$tmp/generated" || die "Invalid managed rule markers: $path"
    write_file "$path" "$tmp/generated"
)

agent_path() {
    case $1 in
        home) printf '%s' "$HOME";; config) printf '%s' "$config";;
        codex) printf '%s' "$codex";; claude) printf '%s' "$claude";;
        pi) printf '%s' "$pi";; gemini) printf '%s' "$gemini";;
        copilot) printf '%s' "$copilot";;
    esac
}
skill_path() {
    case $1 in
        shared) printf '%s\n' "$HOME/.agents/skills";;
        opencode) printf '%s\n' "$config/opencode/skills";;
        cursor) printf '%s\n' "$HOME/.cursor/skills";;
        kiro) printf '%s\n' "$HOME/.kiro/skills";;
        windsurf) printf '%s\n' "$HOME/.codeium/windsurf/skills";;
        *) printf '%s/skills\n' "$(agent_path "$1")";;
    esac
}
selected() {
    if [ -z "$selection" ]; then return 0; fi
    case "$selection " in *" $1 "*) return 0;; *) return 1;; esac
}

configure_aider() (
    file=$HOME/.aider.conf.yml cfg=/dev/null
    [ ! -L "$file" ] || die "Refusing to modify symlink: $file"
    if [ -f "$file" ]; then cfg=$file; fi
    DESTINATION="$1" awk -f "$root/scripts/aider-read.awk" "$cfg" > "$tmp/generated" ||
        { printf 'Add %s to read in %s using its existing YAML format.\n' "$1" "$file" >&2; exit 0; }
    write_file "$file" "$tmp/generated"
)
configure_kilo() (
    directory=$(dirname -- "$1")
    file=$directory/kilo.jsonc
    for candidate in "$file" "$directory/kilo.json" "$directory/config.json"; do
        if [ -f "$candidate" ]; then file=$candidate; break; fi
    done
    [ ! -L "$file" ] || die "Refusing to modify symlink: $file"
    cfg=$file
    if [ ! -f "$cfg" ]; then cfg=$tmp/empty-json; printf '{}\n' > "$cfg"; fi
    DESTINATION="$1" awk -f "$root/scripts/kilo-instructions.awk" "$cfg" > "$tmp/generated" ||
        { printf 'Add %s to instructions in %s using its existing JSONC format.\n' "$1" "$file" >&2; exit 0; }
    write_file "$file" "$tmp/generated"
)

hash_file() {
    if command -v sha256sum >/dev/null 2>&1; then sha256sum < "$1"
    else shasum -a 256 < "$1"; fi | awk '{print $1}'
}
retire_file() {
    if [ "$dry" -eq 1 ]; then printf 'would-retire: %s\n' "$1"; return; fi
    rm -- "$1"
    printf 'retire: %s\n' "$1"
}
retire_old_skills() (
    directory=$1
    [ -d "$directory" ] && [ ! -L "$directory" ] && [ ! -e "$directory/.git" ] || exit 0
    while IFS='|' read -r name markdown json; do
        old=$directory/$name.json
        if [ -f "$old" ] && [ ! -L "$old" ] && [ "$(hash_file "$old")" = "$json" ]; then retire_file "$old"; fi
        skill=$directory/$name
        old=$skill/SKILL.md
        if [ ! -d "$root/skills/$name" ] && [ ! -L "$skill" ] &&
           [ -f "$old" ] && [ ! -L "$old" ] && [ "$(hash_file "$old")" = "$markdown" ] &&
           [ "$(find "$skill" -mindepth 1 -maxdepth 1 | awk 'END{print NR}')" -eq 1 ]; then
            retire_file "$old"
            if [ "$dry" -eq 0 ]; then rmdir "$skill"; fi
        fi
    done < "$root/scripts/retired-skills.tsv"
)

install_skill() (
    source=$1 destination=$2
    marker=$destination/.devskills-files
    if [ -L "$destination" ] || [ -e "$destination/.git" ] || [ -L "$marker" ]; then
        printf 'keep existing skill: %s\n' "$destination"; exit 0
    fi
    (cd "$source" && find . -type f | LC_ALL=C sort) > "$tmp/files"
    : > "$tmp/manifest"
    previous=/dev/null
    if [ -f "$marker" ]; then previous=$marker; fi
    while IFS='|' read -r checksum relative; do
        case $relative in ./*) ;; *) die "Invalid skill path in $marker";; esac
        case /$relative/ in */../*) die "Invalid skill path in $marker";; esac
        path=$destination/$relative
        if [ ! -f "$path" ] || [ -L "$path" ] || [ "$(hash_file "$path")" != "$checksum" ]; then
            printf 'keep locally changed skill: %s\n' "$destination"; exit 0
        fi
    done < "$previous"
    if [ "$previous" = /dev/null ] && [ -d "$destination" ]; then
        if [ "$(find "$destination" -mindepth 1 -maxdepth 1 | awk 'END{print NR}')" -ne 1 ] ||
           [ ! -f "$destination/SKILL.md" ] || [ -L "$destination/SKILL.md" ]; then
            printf 'keep existing skill: %s\n' "$destination"; exit 0
        fi
        checksum=$(hash_file "$destination/SKILL.md")
        if ! cmp -s "$source/SKILL.md" "$destination/SKILL.md" &&
           ! awk -F '|' -v name="$(basename "$source")" -v checksum="$checksum" \
               '$1 == name && $2 == checksum { found=1 } END { exit !found }' "$root/scripts/retired-skills.tsv"; then
            printf 'keep existing skill: %s\n' "$destination"; exit 0
        fi
        printf '%s|./SKILL.md\n' "$checksum" > "$tmp/previous"
        previous=$tmp/previous
    fi
    while IFS= read -r relative; do
        relative=${relative#./}
        path=$destination/$relative
        parent=$(dirname -- "$path")
        while [ "$parent" != "$destination" ]; do
            [ ! -L "$parent" ] || die "Refusing to modify symlink: $parent"
            parent=$(dirname -- "$parent")
        done
        checksum=$(hash_file "$source/$relative")
        if [ -L "$path" ] || { [ -e "$path" ] && ! grep -Fq "|./$relative" "$previous" &&
            ! cmp -s "$source/$relative" "$path"; }; then
            printf 'keep locally changed skill: %s\n' "$destination"; exit 0
        fi
        printf '%s|./%s\n' "$checksum" "$relative" >> "$tmp/manifest"
    done < "$tmp/files"
    while IFS= read -r relative; do
        relative=${relative#./}
        write_file "$destination/$relative" "$source/$relative"
    done < "$tmp/files"
    while IFS='|' read -r checksum relative; do
        if ! grep -Fxq "$relative" "$tmp/files"; then retire_file "$destination/$relative"; fi
    done < "$previous"
    write_file "$marker" "$tmp/manifest"
)

if [ "$retire" -eq 1 ]; then
    launcher=$(absolute "${DEVSK_BIN_DIR:-}" "$HOME/.local/bin")/devsk
    if [ -f "$launcher" ] && [ ! -L "$launcher" ] && grep -Fxq '# Managed by devsk' "$launcher"; then
        retire_file "$launcher"
    fi
    if command -v jq >/dev/null 2>&1; then
        for file in "$codex/hooks.json" "$claude/settings.json"; do
            if [ -f "$file" ] && [ ! -L "$file" ]; then
                jq -f "$root/scripts/legacy-hooks.jq" "$file" > "$tmp/generated"
                if [ "$(jq -cS . "$file")" != "$(jq -cS . "$tmp/generated")" ]; then
                    write_file "$file" "$tmp/generated"
                fi
            fi
        done
    else
        printf '%s\n' 'Install jq to retire old watcher entries from native JSON settings.' >&2
    fi
fi

. "$root/scripts/install-prompt-hooks.sh"
printf '%s\n' "$HOME/.agents/skills" > "$tmp/skill-roots"
while IFS='|' read -r agent base relative skills workspace format; do
    selected "$agent" || continue
    path=$(agent_path "$base")/$relative
    if [ "$agent" = codex ] && [ -e "$codex/AGENTS.override.md" ]; then path=$codex/AGENTS.override.md; fi
    header=
    if [ "$agent" = kiro ]; then header=kiro; fi
    install_rule "$path" "$header"
    skill_path "$skills" >> "$tmp/skill-roots"
    case $agent in
        cursor) printf 'Cursor User Rules: paste %s into Cursor Settings > Rules > User Rules.\n' "$path";;
        aider) configure_aider "$path";;
        kilo) configure_kilo "$path";;
        codex|claude|copilot|opencode)
            if [ "$prompt_hooks" -eq 1 ]; then install_prompt_hook "$agent" "$path"; fi;;
    esac
done < "$root/rules/targets.tsv"

if [ -z "$selection" ]; then
    for old in "$HOME/.github/skills" "$HOME/.windsurf/skills" "$HOME/.gemini/config/skills" "$gemini/antigravity-cli/skills"; do
        retire_old_skills "$old"
    done
fi
LC_ALL=C sort -u "$tmp/skill-roots" > "$tmp/unique"
while IFS= read -r directory; do
    if [ -L "$directory" ] || [ -e "$directory/.git" ]; then
        printf 'leave existing skill root: %s\n' "$directory"; continue
    fi
    retire_old_skills "$directory"
    for spec in "$root"/skills/*/SKILL.md; do
        [ -f "$spec" ] || die 'No native skills found.'
        source=$(dirname -- "$spec")
        install_skill "$source" "$directory/$(basename "$source")"
    done
done < "$tmp/unique"

if [ "$global_only" -eq 0 ]; then
    if [ -n "$target" ] && ! grep -Fxq "$target" "$tmp/registered"; then printf '%s\n' "$target" >> "$tmp/registered"; fi
    while IFS= read -r directory; do
        [ -n "$directory" ] || continue
        if [ ! -d "$directory" ] && [ "$directory" != "$target" ]; then
            printf 'skipped missing workspace: %s\n' "$directory" >&2; continue
        fi
        [ ! -L "$directory" ] || die "Refusing to install into a symlinked workspace: $directory"
        if [ "$directory" != "$root" ]; then install_rule "$directory/AGENTS.md"; fi
        while IFS='|' read -r agent base relative skills workspace format; do
            selected "$agent" || continue
            if [ -n "$workspace" ]; then install_rule "$directory/$workspace" "$format"; fi
        done < "$root/rules/targets.tsv"
    done < "$tmp/registered"
    if [ -n "$target" ] || [ -s "$tmp/registered" ]; then write_file "$registry" "$tmp/registered"; fi
fi
