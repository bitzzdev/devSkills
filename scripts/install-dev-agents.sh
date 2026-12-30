# Sourced after the installer defines its file helpers.
dev_agent_body() {
    cat "$root/rules/dev-agent.md"
    printf '\n## Shared rules from AGENTS.md\n\n'
    cat "$root/rules/AGENTS.md"
    printf '\n## Personal rules from bitzzdev.md\n\n'
    cat "$root/rules/bitzzdev.md"
}

install_dev_agent() (
    destination=$1 kind=$2
    enabled=${3:-$personal}
    marker='<!-- Managed by devSkills: Dev profile -->'
    if [ -e "$destination" ] || [ -L "$destination" ]; then
        if [ -L "$destination" ] || [ ! -f "$destination" ] || ! grep -Fxq "$marker" "$destination"; then
            printf 'keep existing Dev profile: %s\n' "$destination"
            return
        fi
        if [ "$enabled" -eq 0 ]; then retire_file "$destination"; return; fi
    fi
    [ "$enabled" -eq 1 ] || return 0
    description='Implements and verifies software changes under the shared and Bitzzdev rules.'
    {
        case $kind in
            toml)
                printf 'name = "Dev"\ndescription = "%s"\ndeveloper_instructions = %s\n' "$description" "'''";;
            plain) ;;
            *)
                printf '%s\ndescription: %s\n' '---' "$description"
                case $kind in
                    named) printf 'name: dev\n';;
                    copilot) printf 'name: Dev\n';;
                    mode) printf 'mode: all\n';;
                    gemini) printf 'name: dev\nkind: local\n';;
                    antigravity) printf 'name: dev\nmainAgent: true\nsubagent: true\n';;
                esac
                printf '%s\n\n' '---';;
        esac
        dev_agent_body
        case $kind in
            toml) printf "%s\n" "'''";;
            template) printf '\n## Task\n\n$ARGUMENTS\n';;
        esac
    } > "$tmp/dev-agent"
    write_file "$destination" "$tmp/dev-agent"
)
