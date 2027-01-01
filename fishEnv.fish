#!/usr/bin/env fish

function __devskills_save_env
    set -l key_name
    set -l secret_val

    if not read --prompt-str 'Enter key name: ' key_name
        return 1
    end
    set key_name (string trim -- "$key_name")
    if not string match --quiet --regex '^[A-Za-z_][A-Za-z0-9_]*$' -- "$key_name"
        echo 'Error: Use a valid environment variable name.' >&2
        return 1
    end

    if not read --silent --line --prompt-str 'Enter secret value: ' secret_val
        return 1
    end
    if test -z "$secret_val"
        echo 'Error: Secret value cannot be empty.' >&2
        return 1
    end
    if not set --universal --export -- "$key_name" "$secret_val"
        return 1
    end
    if set --query --global -- "$key_name"
        set --erase --global -- "$key_name"; or return 1
    end
    printf 'Saved %s\n' "$key_name"
end

__devskills_save_env
set -l __devskills_result $status
functions --erase __devskills_save_env
test "$__devskills_result" -eq 0
