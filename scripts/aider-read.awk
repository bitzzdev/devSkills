function yaml_string(value,    result,i,c) {
    result = "\""
    for (i = 1; i <= length(value); i++) {
        c = substr(value,i,1)
        if (c == "\\" || c == "\"") result = result "\\"
        result = result c
    }
    return result "\""
}
{ lines[NR] = $0; if (index($0,ENVIRON["DESTINATION"])) found=1 }
END {
    for (i=1;i<=NR;i++) {
        if (lines[i] ~ /^read:[ \t]*/) {
            if (read_line) exit 2
            read_line=i
        }
        if (lines[i] ~ /^(---|\.\.\.|[{\[%])/) complex=1
    }
    if (found) { for (i=1;i<=NR;i++) print lines[i]; exit }
    entry="- " yaml_string(ENVIRON["DESTINATION"])
    if (!read_line) {
        if (complex) exit 2
        for (i=1;i<=NR;i++) print lines[i]
        print "read:\n  " entry
        exit
    }
    value=lines[read_line]
    sub(/^read:[ \t]*/,"",value)
    indent="  "
    if (value == "" || value ~ /^#/) {
        for (j=read_line+1;j<=NR;j++) {
            if (lines[j] ~ /^[ \t]*($|#)/) continue
            if (match(lines[j],/^[ \t]*-[ \t]+/)) {
                match(lines[j],/^[ \t]*/)
                indent=substr(lines[j],1,RLENGTH)
            } else if (lines[j] ~ /^[ \t]/) exit 2
            break
        }
    } else if (value !~ /^[A-Za-z0-9_./~ -]+$/) exit 2
    for (i=1;i<=NR;i++) {
        if (i != read_line) { print lines[i]; continue }
        if (value=="" || value ~ /^#/) print lines[i]
        else print "read:\n  - " yaml_string(value)
        print indent entry
    }
}
