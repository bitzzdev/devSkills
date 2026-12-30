#!/bin/sh
set -eu
root=$(CDPATH= cd -P -- "$(dirname -- "$0")/.." && pwd)
for file in "$root"/skills/*/SKILL.md; do
    [ -f "$file" ] || { echo 'No skills found.' >&2; exit 1; }
    name=$(basename -- "$(dirname -- "$file")")
    printf '%s\n' "$name" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$'
    awk -v name="$name" '
        NR == 1 { if ($0 != "---") exit 1; next }
        $0 == "---" && !closed { closed=1; next }
        !closed && $0 == "name: " name { valid_name++ }
        !closed && /^description: [^[:space:]]/ { description++ }
        closed && /[^[:space:]]/ { body=1 }
        END { if (valid_name != 1 || description != 1 || !body) exit 1 }
    ' "$file" || { printf 'Invalid frontmatter: %s\n' "$file" >&2; exit 1; }
done
grep -Fxq '## Use installed skills on demand' "$root/rules/AGENTS.md"
test "$(cat "$root/rules/AGENTS.md" "$root/rules/bitzzdev.md" | wc -c)" -lt 5800
awk -F'|' 'NF != 4 || seen[$1]++ {exit 1} END {if (!NR) exit 1}' "$root/rules/targets.tsv"
awk -F'|' 'NR==FNR {required[$1]=1; next}
    NF != 4 || !($1 in required) || seen[$1]++ {exit 1}
    END {for (name in required) if (!(name in seen)) exit 1}
' "$root/rules/targets.tsv" "$root/rules/dev-agents.tsv"
if grep -Fq "'''" "$root/rules/dev-agent.md" "$root/rules/AGENTS.md" "$root/rules/bitzzdev.md"; then
    echo 'Dev profile rules contain the TOML literal string delimiter.' >&2
    exit 1
fi
if git -C "$root" ls-files '*.py' | grep -q .; then
    echo 'Unexpected Python source in the catalog.' >&2
    exit 1
fi
printf '%s\n' 'Native rules and skills passed validation.'
