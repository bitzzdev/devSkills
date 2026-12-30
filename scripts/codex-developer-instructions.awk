# Edit one top-level TOML string while preserving the rest of the user's config.
function encode(text,    i, char, result) {
    for (i = 1; i <= length(text); i++) {
        char = substr(text, i, 1)
        if (char == "\\" || char == "\"") result = result "\\" char
        else if (char == "\n") result = result "\\n"
        else if (char == "\r") result = result "\\r"
        else if (char == "\t") result = result "\\t"
        else result = result char
    }
    return result
}

# Return the offset just after a quoted string. Record the raw body boundaries.
function quoted(start,    quote, width, pos, char, run) {
    quote = substr(config, start, 1)
    width = substr(config, start, 3) == quote quote quote ? 3 : 1
    bodyStart = start + width
    for (pos = bodyStart; pos <= length(config); pos++) {
        char = substr(config, pos, 1)
        if (quote == "\"" && char == "\\") { pos++; continue }
        if (char == "\n" && width == 1) return 0
        if (char != quote) continue
        if (width == 1) { bodyEnd = pos; return pos + 1 }
        for (run = 1; substr(config, pos + run, 1) == quote; run++) {}
        if (run >= 3) { bodyEnd = pos + run - 3; return pos + run }
        pos += run - 1
    }
    return 0
}

function remove_legacy_mcp(    pos, char, lineStart, depth, tail, size, stop) {
    lineStart = 1
    for (pos = 1; pos <= length(config); pos++) {
        char = substr(config, pos, 1)
        if (char == "\n") { lineStart = 1; continue }
        if (char == " " || char == "\t" || char == "\r") continue
        if (char == "#") { pos += index(substr(config, pos), "\n") - 2; continue }
        if (lineStart && !depth && char == "[") {
            tail = substr(config, pos)
            if (match(tail, /^\[mcp_servers\.devsk\][ \t\r]*\n[ \t]*command[ \t]*=[ \t]*"python3"[ \t\r]*\n[ \t]*args[ \t]*=[ \t]*\["[^"\r\n]*mcp-server\/server\.py"\][ \t\r]*\n([ \t]*startup_timeout_sec[ \t]*=[ \t]*60[ \t\r]*\n)?/)) {
                size = RLENGTH
                if (substr(tail, size + 1) ~ /^([ \t\r]*(#[^\n]*)?\n)*([ \t]*\[|$)/) {
                    config = substr(config, 1, pos - 1) substr(config, pos + size)
                    pos--
                    continue
                }
            }
        }
        lineStart = 0
        if (char == "\"" || char == "\047") {
            stop = quoted(pos)
            if (!stop) return
            pos = stop - 1
        } else if (char == "[" || char == "{") depth++
        else if (char == "]" || char == "}") depth--
    }
}

{ config = config $0 "\n" }

END {
    if (config ~ /^\357\273\277/) {
        bom = substr(config, 1, 3)
        config = substr(config, 4)
    }
    remove_legacy_mcp()
    while ((getline line < ENVIRON["DEV_RULES_FILE"]) > 0) rules = rules line "\n"
    close(ENVIRON["DEV_RULES_FILE"])
    if (!length(rules)) exit 2
    begin = "<!-- BEGIN DEVSKILLS DEVELOPER INSTRUCTIONS -->"
    finish = "\\n<!-- END DEVSKILLS DEVELOPER INSTRUCTIONS -->\\n\\n"
    sub(/[\r\n]+$/, "", rules)
    managed = encode(begin "\n" rules) finish

    atLineStart = 1
    for (pos = 1; pos <= length(config); pos++) {
        char = substr(config, pos, 1)
        if (char == "\n") { atLineStart = 1; continue }
        if (char == " " || char == "\t" || char == "\r") continue
        if (char == "#") {
            pos += index(substr(config, pos), "\n") - 2
            continue
        }

        if (atLineStart && !depth) {
            if (char == "[") {
                if (substr(config, pos) ~ /^\[\[?[ \t]*["\047]?developer_instructions["\047]?[ \t]*(\.|\])/) exit 2
                break
            }
            tail = substr(config, pos)
            if (match(tail, /^(developer_instructions|"developer_instructions"|\047developer_instructions\047)[ \t]*=/)) {
                start = pos + RLENGTH
                while (substr(config, start, 1) ~ /[ \t]/) start++
                delimiter = substr(config, start, 1)
                if (delimiter != "\"" && delimiter != "\047") exit 2
                stop = quoted(start)
                if (!stop) exit 2
                user = substr(config, bodyStart, bodyEnd - bodyStart)
                if (bodyStart - start == 3) sub(/^\r?\n/, "", user)
                if (delimiter == "\047") user = encode(user)
                if (index(user, begin) == 1) {
                    marker = index(user, finish)
                    if (!marker) exit 2
                    user = substr(user, marker + length(finish))
                }
                replacement = "\"\"\"" managed user "\"\"\""
                printf "%s%s%s%s", bom, substr(config, 1, start - 1), replacement, substr(config, stop)
                exit 0
            }
            # Avoid adding a duplicate key when an escaped top-level key is ambiguous.
            if (tail ~ /^"[^"\n]*\\[^"\n]*"[ \t]*[.=]/ ||
                tail ~ /^(developer_instructions|"developer_instructions"|\047developer_instructions\047)[ \t]*\./) exit 2
        }
        atLineStart = 0
        if (char == "\"" || char == "\047") {
            stop = quoted(pos)
            if (!stop) exit 2
            pos = stop - 1
        } else if (char == "[" || char == "{") depth++
        else if (char == "]" || char == "}") depth--
    }

    printf "%sdeveloper_instructions = \"\"\"%s\"\"\"\n%s", bom, managed, config
}
