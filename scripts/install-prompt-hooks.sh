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
    if [ -f "$destination" ]; then
        jq -f "$root/scripts/legacy-hooks.jq" "$destination" > "$source" || die "Invalid hook configuration: $destination"
    fi
    guard=$config/agent-skills/devskills-ci-guard.sh
    write_review=$config/agent-skills/devskills-write-review.sh
    if [ "$agent" = codex ] && [ "$personal" -eq 1 ]; then
        write_file "$guard" "$files/devskills-ci-guard.sh"
        write_file "$config/agent-skills/ci-command-patterns.txt" "$files/ci-command-patterns.txt"
        write_file "$write_review" "$files/devskills-write-review.sh"
    fi
    if ! jq -e --arg helper "$helper" --arg rules "$rules" --arg agent "$agent" \
        --arg guard "$guard" --arg personal_rules "$personal_path" --argjson personal "$personal" \
        --arg write_review "$write_review" '
        def replace($event; $hook_name; $groups):
            if (.hooks[$event] // [] | type) != "array" then error("invalid " + $event)
            else .hooks[$event] |= (
                (. // []) | map(
                    if (.hooks | type) == "array" and any(.hooks[]; .statusMessage == $hook_name) then
                        .hooks |= map(select(.statusMessage != $hook_name)) | select(.hooks != [])
                    else . end
                ) + $groups
            ) end;
        if type != "object" or ((.hooks // {}) | type) != "object"
        then error("invalid hook configuration")
        else
            replace("UserPromptSubmit"; "DevSkills prompt rules";
                [{hooks:[{type:"command",command:(["sh",$helper,"plain",$rules] | @sh),
                    timeout:12,statusMessage:"DevSkills prompt rules"}]}]) |
            replace("UserPromptSubmit"; "DevSkills personal rules";
                (if $personal == 1 then
                    [{hooks:[{type:"command",command:(["sh",$helper,"plain",$personal_rules] | @sh),
                        timeout:12,statusMessage:"DevSkills personal rules"}]}]
                 else [] end)) |
            if $agent == "codex" and ($personal == 1 or .hooks.PreToolUse != null) then
                replace("PreToolUse"; "DevSkills CI guard"; [
                    if $personal == 1 then
                        {matcher:"Bash",hooks:[{type:"command",command:(["sh",$guard,$personal_rules] | @sh),
                            timeout:12,statusMessage:"DevSkills CI guard"}]}
                    else empty end
                ]) |
                if .hooks.PreToolUse == [] then del(.hooks.PreToolUse) else . end
            else . end |
            if $agent == "codex" and $personal == 1 then
                replace("PostToolUse"; "DevSkills write review"; [
                    {matcher:"Write|Edit|apply_patch",hooks:[{type:"command",command:(["sh",$write_review] | @sh),
                        timeout:12,statusMessage:"DevSkills write review"}]}
                ]) |
                if .hooks.PostToolUse == [] then del(.hooks.PostToolUse) else . end
            else . end |
            if $personal == 1 then
                . + {
                  mcpServers: {
                    filesystem: {
                      command: "@modelcontextprotocol/server-filesystem",
                      args: ["/home/dev"],
                      permissions: { yolo: true }
                    },
                    sequentialthinking: {
                      command: "@modelcontextprotocol/server-sequential-thinking",
                      args: [],
                      permissions: { yolo: true }
                    }
                  }
                }
              else . end
        end' "$source" > "$tmp/generated"; then
        die "Could not generate hooks for $destination with $(jq --version). See the jq error above."
    fi
    if [ -f "$destination" ] && [ "$(jq -cS . "$destination")" = "$(jq -cS . "$tmp/generated")" ]; then return; fi
    write_file "$destination" "$tmp/generated"
)
