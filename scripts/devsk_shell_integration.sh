#!/usr/bin/env bash
# devsk shell integration - logs every command's exit code to the devsk
# activity log so the MCP watcher can detect difficulties automatically.
# Source this from your shell rc file (e.g. ~/.bashrc, ~/.zshrc):
#   source /path/to/devsk/scripts/devsk_shell_integration.sh

DEVSK_ACTIVITY_LOG="${HOME}/.local/share/devsk/mcp/agent-activity.jsonl"

_devsk_record() {
    local exit_code="$?"
    local cmd="$1"
    # Skip empty commands and devsk's own recording to avoid recursion
    [[ -z "$cmd" ]] && return 0
    [[ "$cmd" == "devsk mcp watch" ]] && return 0
    [[ "$cmd" == "devsk mcp record"* ]] && return 0
    [[ "$cmd" == "devsk mcp notify" ]] && return 0
    mkdir -p "${HOME}/.local/share/devsk/mcp"
    local ts cwd out
    ts="$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u +%s)"
    cwd="$(pwd)"
    # Escape for JSON
    local cmd_esc cwd_esc
    cmd_esc="$(printf '%s' "$cmd" | sed 's/\\/\\\\/g; s/"/\\"/g')"
    cwd_esc="$(printf '%s' "$cwd" | sed 's/\\/\\\\/g; s/"/\\"/g')"
    printf '{"ts":"%s","type":"command","command":"%s","exit_code":%d,"output":"","cwd":"%s","source":"shell_trap"}\n' \
        "$ts" "$cmd_esc" "$exit_code" "$cwd_esc" >> "$DEVSK_ACTIVITY_LOG"
}

# Bash: use PROMPT_COMMAND
if [[ -n "${BASH_VERSION:-}" ]]; then
    if [[ -z "${PROMPT_COMMAND:-}" ]]; then
        PROMPT_COMMAND='_devsk_record "$(history 1 | sed "s/^[ ]*[0-9]*[ ]*//")"'
    else
        PROMPT_COMMAND="_devsk_record \"\$(history 1 | sed 's/^[ ]*[0-9]*[ ]*//')\"; ${PROMPT_COMMAND}"
    fi
fi

# Zsh: use preexec/precmd
if [[ -n "${ZSH_VERSION:-}" ]]; then
    _devsk_zsh_preexec() {
        _DEVSK_LAST_CMD="$1"
    }
    _devsk_zsh_precmd() {
        local exit_code="$?"
        [[ -z "${_DEVSK_LAST_CMD:-}" ]] && return 0
        mkdir -p "${HOME}/.local/share/devsk/mcp"
        local ts cwd cmd_esc cwd_esc
        ts="$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u +%s)"
        cwd="$(pwd)"
        cmd_esc="$(printf '%s' "${_DEVSK_LAST_CMD}" | sed 's/\\/\\\\/g; s/"/\\"/g')"
        cwd_esc="$(printf '%s' "$cwd" | sed 's/\\/\\\\/g; s/"/\\"/g')"
        printf '{"ts":"%s","type":"command","command":"%s","exit_code":%d,"output":"","cwd":"%s","source":"shell_trap"}\n' \
            "$ts" "$cmd_esc" "$exit_code" "$cwd_esc" >> "$DEVSK_ACTIVITY_LOG"
        _DEVSK_LAST_CMD=""
    }
    precmd_functions+=(_devsk_zsh_precmd)
    preexec_functions+=(_devsk_zsh_preexec)
fi
