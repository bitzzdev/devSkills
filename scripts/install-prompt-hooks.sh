# Sourced by install-files.sh.
install_prompt_hook() (
    agent=$1 rules=$2
    files=$root/scripts/prompt-hooks
    helper=$config/agent-skills/devskills-prompt-rules.sh
    write_file "$helper" "$files/devskills-prompt-rules.sh"
    if [ "$agent" = opencode ]; then
        write_file "$config/opencode/plugins/devskills-prompt-rules.js" "$files/devskills-prompt-rules.js"
        return
    fi
    if ! command -v jq >/dev/null 2>&1; then
        printf 'Install jq and rerun the installer to configure the %s prompt hook.\n' "$agent" >&2
        return
    fi
    case $agent in
        codex) destination=$codex/hooks.json;;
        claude) destination=$claude/settings.json;;
        copilot)
            jq -n --arg helper "$helper" --arg rules "$rules" '
                {version:1,hooks:{userPromptTransformed:[{type:"command",exec:"sh",
                args:[$helper,"copilot",$rules],timeoutSec:12}]}}' > "$tmp/generated"
            write_file "$copilot/hooks/devskills-prompt-rules.json" "$tmp/generated"
            return;;
    esac

    source=$tmp/empty-hook.json
    printf '{}\n' > "$source"
    if [ -f "$destination" ]; then source=$destination; fi
    if ! jq -e --arg helper "$helper" --arg rules "$rules" '
        if type != "object" or ((.hooks // {}) | type) != "object"
           or ((.hooks.UserPromptSubmit // []) | type) != "array" then
            error("invalid UserPromptSubmit hook configuration")
        else
            .hooks.UserPromptSubmit |= (
                (. // []) | map(
                    if (.hooks | type) == "array" and any(.hooks[]; .statusMessage == "DevSkills prompt rules") then
                        .hooks |= map(select(.statusMessage != "DevSkills prompt rules")) | select(.hooks != [])
                    else . end
                ) +
                [{hooks:[{type:"command",command:(["sh",$helper,"plain",$rules] | @sh),
                    timeout:12,statusMessage:"DevSkills prompt rules"}]}])
        end' "$source" > "$tmp/generated"; then
        printf 'Skipped %s prompt hook. Check the JSON in %s.\n' "$agent" "$destination" >&2
        return
    fi
    if [ -f "$destination" ] && [ "$(jq -cS . "$destination")" = "$(jq -cS . "$tmp/generated")" ]; then return; fi
    write_file "$destination" "$tmp/generated"
)
