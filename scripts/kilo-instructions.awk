# Insert one path in the root JSONC instructions array, preserving comments.
{ text = text $0 "\n" }
function quoted(value,    result,i,c) {
    result = "\""
    for (i = 1; i <= length(value); i++) {
        c = substr(value,i,1)
        if (c == "\\" || c == "\"") result = result "\\"
        result = result c
    }
    return result "\""
}
END {
    for (i = 1; i <= length(text);) {
        c = substr(text,i,1)
        pair = substr(text,i,2)
        if (c ~ /[ \t\r\n]/) { i++; continue }
        if (pair == "//") {
            end = index(substr(text,i),"\n")
            if (!end) break
            i += end
            continue
        }
        if (pair == "/*") {
            end = index(substr(text,i+2),"*/")
            if (!end) exit 2
            i += end + 3
            continue
        }
        start[++count] = i
        if (c == "\"") {
            j = i + 1
            while (j <= length(text) && substr(text,j,1) != "\"") {
                if (substr(text,j,1) == "\\") j++
                j++
            }
            if (j > length(text)) exit 2
            words[count] = substr(text,i,j-i+1)
            i = j + 1
        } else {
            words[count] = c
            i++
        }
    }
    if (words[1] != "{" || words[count] != "}") exit 2
    path = quoted(ENVIRON["DESTINATION"])
    for (i = 1; i <= count; i++) {
        c = words[i]
        if (c == "\"instructions\"" && depth == 1 && words[i+1] == ":") {
            if (words[i+2] != "[") exit 2
            for (j = i+3; j <= count && words[j] != "]"; j++) {
                if (words[j] == path) { printf "%s", text; exit }
            }
            if (j > count) exit 2
            position = start[i+2]
            inserted = "\n    " path (words[i+3]=="]" ? "" : ",") "\n"
            break
        }
        if (c == "{" || c == "[") depth++
        if (c == "}" || c == "]") depth--
    }
    if (!position) {
        position = start[1]
        inserted = "\n  \"instructions\": [" path "]" (words[2]=="}" ? "" : ",") "\n"
    }
    printf "%s%s%s", substr(text,1,position), inserted, substr(text,position+1)
}
