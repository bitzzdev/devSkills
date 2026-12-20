function pull_agent_skills --description 'Refresh installed skills from the devsk checkout'
    set -l bin "$HOME/.local/bin"
    if set -q DEVSK_BIN_DIR[1]
        set bin "$DEVSK_BIN_DIR"
    end
    if test -x "$bin/devsk"
        "$bin/devsk" update $argv
    else
        command devsk update $argv
    end
end
