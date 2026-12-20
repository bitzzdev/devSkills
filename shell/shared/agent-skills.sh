# Shared shell integration for bitzzdev/devSkills.

pull_agent_skills() {
    local launcher="${DEVSK_BIN_DIR:-$HOME/.local/bin}/devsk"
    if [ -x "$launcher" ]; then
        "$launcher" update "$@"
    else
        command devsk update "$@"
    fi
}

clone_agent_skills() {
    pull_agent_skills "$@"
}

skill() {
    case "${1:-}" in
        -p|--pull|-c|--clone)
            shift
            pull_agent_skills "$@"
            ;;
        *)
            printf '%s\n' 'Usage: skill -p [--dry-run] (refresh installed skills from devsk origin)'
            return 1
            ;;
    esac
}

alias skill-pull='pull_agent_skills'
alias skill-clone='clone_agent_skills'
