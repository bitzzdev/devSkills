#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd -P "$(dirname "$0")/.." && pwd)"
INSTALL="$ROOT_DIR/install.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
fail() { echo "FAIL: $1" >&2; exit 1; }
shopt -s nullglob

# A skill is personal when its skills/<name>.json declares personal: true.
is_personal_skill() {
  python3 - "$1" <<'PYEOF'
import sys, json
from pathlib import Path
try:
    data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    sys.exit(0 if data.get("personal") is True else 1)
except Exception:
    sys.exit(1)
PYEOF
}

# A skill is a rule when its skills/<name>.json declares category: rules.
is_rule_skill() {
  python3 - "$1" <<'PYEOF'
import sys, json
from pathlib import Path
try:
    data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    sys.exit(0 if data.get("category") == "rules" else 1)
except Exception:
    sys.exit(1)
PYEOF
}

all_skills=()
personal_skills=()
standard_skills=()
rule_skills=()
for skill_file in "$ROOT_DIR"/skills/*.json; do
  [[ -f "$skill_file" ]] || continue
  skill_name="$(basename "$skill_file" .json)"
  all_skills+=("$skill_name")
  if is_personal_skill "$skill_file"; then
    personal_skills+=("$skill_name")
  elif is_rule_skill "$skill_file"; then
    rule_skills+=("$skill_name")
  else
    standard_skills+=("$skill_name")
  fi
done
(( ${#all_skills[@]} > 0 )) || fail "no skills found"
(( ${#standard_skills[@]} > 0 )) || fail "no standard skills found"

# Dry run must not write anything.
HOME="$TMP/dry" "$INSTALL" --dry-run > "$TMP/dry.log"
[[ ! -e "$TMP/dry/.agents/skills" ]] || fail "dry run created a directory"
grep -q 'Would copy' "$TMP/dry.log" || fail "dry run did not list copies"
for name in "${personal_skills[@]}"; do
  ! grep -Eq "Would copy .*/${name}" "$TMP/dry.log" || fail "dry run listed personal skill: $name"
done
for name in "${rule_skills[@]}"; do
  ! grep -Eq "Would copy .*/${name}" "$TMP/dry.log" || fail "dry run listed rule skill without --all: $name"
done

# Default install: standard skills only, to each agent's skills/ directory.
HOME="$TMP/install" "$INSTALL" > "$TMP/install.log"
for target in "$TMP/install/.agents/skills" "$TMP/install/.claude/skills" "$TMP/install/.kiro/skills"; do
  for name in "${standard_skills[@]}"; do
    destination="$target/$name.json"
    [[ -f "$destination" ]] || fail "standard skill was not copied: $destination"
    cmp -s "$ROOT_DIR/skills/$name.json" "$destination" || fail "skill differs in $destination"
  done
  for name in "${personal_skills[@]}"; do
    destination="$target/$name.json"
    [[ ! -e "$destination" ]] || fail "personal skill was copied without --personal: $destination"
  done
  for name in "${rule_skills[@]}"; do
    destination="$target/$name.json"
    [[ ! -e "$destination" ]] || fail "rule skill was copied without --all: $destination"
  done
done

# --personal includes personal skills.
HOME="$TMP/personal" "$INSTALL" --personal > "$TMP/personal.log"
for target in "$TMP/personal/.agents/skills" "$TMP/personal/.claude/skills" "$TMP/personal/.kiro/skills"; do
  for name in "${standard_skills[@]}"; do
    destination="$target/$name.json"
    [[ -f "$destination" ]] || fail "standard skill was not copied with --personal: $destination"
  done
  for name in "${personal_skills[@]}"; do
    destination="$target/$name.json"
    [[ -f "$destination" ]] || fail "personal skill was not copied with --personal: $destination"
    cmp -s "$ROOT_DIR/skills/$name.json" "$destination" || fail "skill differs with --personal: $destination"
  done
done

# --all installs rule skills into each agent's rules/ directory.
HOME="$TMP/all" "$INSTALL" --all > "$TMP/all.log"
for target in "$TMP/all/.agents/rules" "$TMP/all/.claude/rules" "$TMP/all/.kiro/rules"; do
  for name in "${rule_skills[@]}"; do
    destination="$target/$name.json"
    [[ -f "$destination" ]] || fail "rule skill was not copied with --all: $destination"
    cmp -s "$ROOT_DIR/skills/$name.json" "$destination" || fail "rule skill differs in $destination"
  done
  for name in "${standard_skills[@]}"; do
    destination="$target/${name}.json"
    [[ ! -e "$destination" ]] || fail "standard skill copied to rules dir with --all: $destination"
  done
done
grep -q "rule skills:" "$TMP/all.log" || fail "--all did not report rule skill count"

echo "all installer tests passed (${#standard_skills[@]} standard, ${#rule_skills[@]} rules, ${#personal_skills[@]} personal)"
