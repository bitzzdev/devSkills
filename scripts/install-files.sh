# Sourced by the POSIX installer.
usage() {
    printf '%s\n' 'Usage: sh install.sh [--agent NAME] [--dry-run]' \
      '       sh install.sh --agent codex --personal [--dry-run]' \
      '       sh install.sh --agent codex --bitzzdev [--dry-run]'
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
dry=0 personal=0 selection=
personal_config="config/personal.json"
extra_flags=""

while [ "$#" -gt 0 ]; do
    case $1 in
        --agent)
            [ "$#" -gt 1 ] || die "Expected an agent name."
            awk -F '|' -v name="$2" '$1==name {found=1} END {exit !found}' "$root/rules/targets.tsv" ||
                die "Unknown agent: $2"
            selection="$selection $2"
            shift;;
        --global-only) ;;
        --personal) personal=1;;
        --no-personal) personal=0;;
        --dry-run) dry=1;;
        --help|-h) usage; exit 0;;
        --*)
            flag_name=${1#--}
            if [ -f "$root/flags/$flag_name.json" ]; then
                extra_flags="$extra_flags $flag_name"
            else
                usage >&2; die "Unknown option: $1"
            fi;;
        *) usage >&2; die "Unknown option: $1";;
    esac
    shift
done
tmp=$(mktemp -d "${TMPDIR:-/tmp}/devskills-install.XXXXXXXX")
# Dynamic flag system: every JSON in flags/ defines a flag.
# Commands in each flag file are exact shell commands to run.
# Special keywords: personal-skills, personal-hooks (set personal mode).
# Commands starting with "sudo" are run with sudo.
# config array writes content to specified files (e.g. MCP servers to config.toml).
flag_personal_skills="rules/bitzzdev.md"
for flag in $extra_flags; do
    flag_file="$root/flags/$flag.json"
    [ -f "$flag_file" ] || continue
    req_agent=$(command -v jq >/dev/null 2>&1 && jq -r '.requires_agent // empty' "$flag_file" || printf '')
    if [ -n "$req_agent" ]; then
        case "$selection " in *" $req_agent "*) ;; *) die "--$flag requires --agent $req_agent.";; esac
    fi
    flag_personal_skills=$(command -v jq >/dev/null 2>&1 && jq -r .personal_skills[] "$flag_file" 2>/dev/null || printf "rules/bitzzdev.md")
    command -v jq >/dev/null 2>&1 && jq -r '.commands[]' "$flag_file" > "$tmp/flag-commands" || printf '' > "$tmp/flag-commands"
    while IFS= read -r cmd; do
        [ -z "$cmd" ] && continue
        case $cmd in
            personal-skills)
                personal=1
                ;;
            personal-hooks)
                personal=1
                ;;
            *)
                if [ "$dry" -eq 1 ]; then printf "would-run: %s\n" "$cmd"; continue; fi
                case $cmd in
                    sudo\ *)
                        if command -v sudo >/dev/null 2>&1; then
                            printf "Running with sudo: %s\n" "$cmd"
                            $cmd || die "Command failed: $cmd"
                        else
                            die "sudo is required but not installed. Cannot run: $cmd"
                        fi;;
                    *)
                        printf "Running: %s\n" "$cmd"
                        $cmd || die "Command failed: $cmd";;
                esac;;
        esac
    done < "$tmp/flag-commands"

    # Write config content to specified files (e.g. MCP servers to config.toml)
    # Idempotent: remove existing sections matching headers in new content, then append.
    command -v jq >/dev/null 2>&1 && jq -c '.config[]?' "$flag_file" > "$tmp/flag-config" 2>/dev/null || printf '' > "$tmp/flag-config"
    while IFS= read -r cfg_entry; do
        [ -z "$cfg_entry" ] && continue
        cfg_file=$(printf '%s' "$cfg_entry" | jq -r '.file')
        cfg_content=$(printf '%s' "$cfg_entry" | jq -r '.content')
        # Resolve MCP binary names to absolute paths (may differ across devices).
        cfg_content=$(printf '%s' "$cfg_content" \
            | sed "s#mcp-server-filesystem#$(command -v mcp-server-filesystem 2>/dev/null || printf mcp-server-filesystem)#g" \
            | sed "s#mcp-server-sequential-thinking#$(command -v mcp-server-sequential-thinking 2>/dev/null || printf mcp-server-sequential-thinking)#g")
        # Substitute variables in file path
        cfg_file=$(printf '%s' "$cfg_file" | sed "s|\$codex|$codex|g")
        if [ "$dry" -eq 1 ]; then
            printf "would-write-config: %s\n" "$cfg_file"
            continue
        fi
        directory=$(dirname -- "$cfg_file")
        mkdir -p "$directory"
        # Remove existing sections from cfg_file that would be overwritten by new content
        if [ -f "$cfg_file" ]; then
            headers=$(printf '%s' "$cfg_content" | grep -o '^\[[^]]*\]' | sort -u)
            for header in $headers; do
                section_name=$(printf '%s' "$header" | sed 's/^\[//;s/\].*$//;s/\..*$//')
                tmp_sec=$(mktemp)
                awk -v sn="$section_name" '
                    BEGIN { skip=0 }
                    /^\[/ {
                        h=$0; sub(/^\[/, "", h); sub(/\].*$/, "", h)
                        top=h; sub(/\..*$/, "", top)
                        if (top == sn) { skip=1; next }
                        skip=0
                    }
                    !skip { print }
                ' "$cfg_file" > "$tmp_sec" && mv "$tmp_sec" "$cfg_file"
            done
        fi
        printf '%s' "$cfg_content" >> "$cfg_file"
        printf 'write-config: %s\n' "$cfg_file"
    done < "$tmp/flag-config"
done

if [ "$personal" -eq 1 ]; then
    case "$selection " in *" codex "*) ;; *) die '--personal requires --agent codex.';; esac
    command -v jq >/dev/null 2>&1 || die 'Install jq before enabling the Codex personal hooks.'
fi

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

if [ "$personal" -eq 1 ]; then
    : > "$tmp/section"
    for skill in $flag_personal_skills; do
        {
            printf '%s\n' "$begin"
            cat "$root/$skill"
            printf '%s\n' "$end"
        } >> "$tmp/section"
    done
else
        {
            printf '%s\n' "$begin"
            cat "$root/rules/AGENTS.md"
            printf '%s\n' "$end"
        } > "$tmp/section"
fi
personal_path=$config/agent-skills/bitzzdev.md
case "$selection " in
    " "|*" codex "*)
        path=$codex/config.toml
        [ ! -L "$path" ] || die "Refusing to modify symlink: $path"
        source=/dev/null
        if [ -e "$path" ]; then [ -f "$path" ] || die "Expected a file at $path"; source=$path; fi
        if [ "$personal" -eq 1 ]; then
            : > "$tmp/codex-personal"
            for skill in $flag_personal_skills; do
                cat "$root/$skill" >> "$tmp/codex-personal"
                printf '\n' >> "$tmp/codex-personal"
            done
            rules=$tmp/codex-personal
        else
            rules=$root/rules/AGENTS.md
        fi
        LC_ALL=C DEV_RULES_FILE="$rules" awk -f "$root/scripts/codex-developer-instructions.awk" "$source" > "$tmp/codex-config" ||
            die "Cannot safely update developer_instructions in $path."
        write_file "$path" "$tmp/codex-config"
        if [ "$personal" -eq 1 ]; then
            # Write each personal skill markdown to the agent-skills dir.
            for skill in $flag_personal_skills; do
                skill_name=$(basename -- "$skill")
                dest="$config/agent-skills/$skill_name"
                write_file "$dest" "$root/$skill"
            done
            write_file "$personal_path" "$root/rules/bitzzdev.md"
        fi;;
esac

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

retire_file() {
    if [ "$dry" -eq 1 ]; then printf 'would-retire: %s\n' "$1"; return; fi
    rm -- "$1"
    printf 'retire: %s\n' "$1"
}
. "$root/scripts/install-prompt-hooks.sh"
while IFS='|' read -r agent base relative; do
    selected "$agent" || continue
    path=$(agent_path "$base")/$relative
    if [ "$agent" = codex ] && [ -e "$codex/AGENTS.override.md" ]; then path=$codex/AGENTS.override.md; fi
    header=
    if [ "$agent" = kiro ]; then header=kiro; fi
    install_rule "$path" "$header"
    case $agent in
        cursor) printf 'Cursor User Rules: paste %s into Cursor Settings > Rules > User Rules.\n' "$path";;
        aider) configure_aider "$path";;
        kilo) configure_kilo "$path";;
        codex|claude|copilot|opencode) install_prompt_hook "$agent" "$path";;
    esac
done < "$root/rules/targets.tsv"

while IFS='|' read -r agent base relative kind; do
    selected "$agent" || continue
    path=$(agent_path "$base")/$relative
    if [ -f "$path" ] && [ ! -L "$path" ] && grep -Fxq '<!-- Managed by devSkills: Dev profile -->' "$path"; then
        retire_file "$path"
    fi
done < "$root/rules/dev-agents.tsv"
