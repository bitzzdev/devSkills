#!/usr/bin/env python3
"""Validate every skill in skills/*.json and enforce token/size budgets.

Each skill JSON needs: name, description, content. Budgets:
- description <= 160 characters
- content <= 100 lines unless in BUDGET_ALLOWLIST
- root AGENTS.md <= 200 lines

Also checks for disallowed em dashes, emoji.
"""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
errors = []
count = 0

EMOJI = re.compile(
    "[\U0001F000-\U0001FAFF\u2600-\u27BF\u2B50\u2B55\u2B1B\u2B1C"
    "\u231A\u231B\u23E9-\u23FA\u2934\u2935\u3030\u303D\u3297\u3299"
    "\uFE0F\u200D]"
)
DASHES = re.compile("[\u2014\u2013\u2015]")

BUDGET_ALLOWLIST = {
    "human-writing",
    "workspace-rules",
}

MAX_DESC = 160
MAX_CONTENT_LINES = 100
MAX_AGENTS_LINES = 200


def check_text(text, label):
    if DASHES.search(text):
        errors.append(f"{label}: contains em or en dashes (human-writing rule)")
    if EMOJI.search(text):
        errors.append(f"{label}: contains emoji (human-writing rule)")


for skill_json in sorted((ROOT / "skills").glob("*.json")):
    name = skill_json.stem
    count += 1
    try:
        data = json.loads(skill_json.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        errors.append(f"{name}: invalid JSON ({exc})")
        continue
    skill_name = data.get("name", name)
    desc = str(data.get("description", "")).strip()
    content = str(data.get("content", ""))
    full_text = f"{skill_name} {desc} {content}"
    check_text(full_text, name)
    if skill_name != name:
        errors.append(f"{name}: name is {skill_name!r}, expected {name!r}")
    if not desc:
        errors.append(f"{name}: missing description")
    elif len(desc) > MAX_DESC:
        errors.append(f"{name}: description is {len(desc)} chars (> {MAX_DESC})")
    content_lines = len(content.splitlines())
    if content_lines > MAX_CONTENT_LINES and name not in BUDGET_ALLOWLIST:
        errors.append(
            f"{name}: content is {content_lines} lines (> {MAX_CONTENT_LINES})"
        )


if (ROOT / "AGENTS.md").is_file():
    lines = len((ROOT / "AGENTS.md").read_text(encoding="utf-8").splitlines())
    if lines > MAX_AGENTS_LINES:
        errors.append(f"AGENTS.md: {lines} lines (> {MAX_AGENTS_LINES})")


if count == 0:
    errors.append("no skills found")

for line in errors:
    print(f"error: {line}")
print(f"Checked {count} skill(s), {len(errors)} problem(s).")
sys.exit(1 if errors else 0)
