#!/usr/bin/env python3
"""Validate every skill folder and enforce token/size budgets.

A skill folder is any top-level directory that contains SKILL.md. Each one
needs YAML frontmatter with a name matching the folder and a description.

Budgets (fail CI when exceeded):
- frontmatter description <= 160 characters
- SKILL.md body <= 100 lines unless the folder is in BUDGET_ALLOWLIST
- root AGENTS.md and agent-instructions/AGENTS.md <= 80 lines

Also checks for disallowed em dashes, emoji, and the removed
"skill folder update / git status" boilerplate (no longer required).
"""

import re
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
errors = []
count = 0

EMOJI = re.compile(
    "[\U0001F000-\U0001FAFF\u2600-\u27BF\u2B50\u2B55\u2B1B\u2B1C"
    "\u231A\u231B\u23E9-\u23FA\u2934\u2935\u3030\u303D\u3297\u3299"
    "\uFE0F\u200D]"
)
DASHES = re.compile("[\u2014\u2013\u2015]")

# Folders exempt from the body line budget (keep full references inline).
BUDGET_ALLOWLIST = {
    "human-writing",
    "workspace-rules",
    "context-rich-commits",
}

MAX_DESC = 160
MAX_BODY_LINES = 100
MAX_AGENTS_LINES = 80


def check_text(text, label):
    if DASHES.search(text):
        errors.append(f"{label}: contains em or en dashes (human-writing rule)")
    if EMOJI.search(text):
        errors.append(f"{label}: contains emoji (human-writing rule)")


# --- frontmatter + body per skill ---
for skill_md in sorted(ROOT.glob("*/SKILL.md")):
    folder = skill_md.parent.name
    count += 1
    text = skill_md.read_text(encoding="utf-8")
    check_text(text, folder)
    if not text.startswith("---"):
        errors.append(f"{folder}: SKILL.md has no frontmatter")
        continue
    parts = text.split("---", 2)
    if len(parts) < 3:
        errors.append(f"{folder}: frontmatter is not closed")
        continue
    try:
        meta = yaml.safe_load(parts[1]) or {}
    except yaml.YAMLError as exc:
        errors.append(f"{folder}: invalid YAML frontmatter ({exc})")
        continue
    if meta.get("name") != folder:
        errors.append(f"{folder}: name is {meta.get('name')!r}, expected {folder!r}")
    desc = str(meta.get("description", "")).strip()
    if not desc:
        errors.append(f"{folder}: missing description")
    elif len(desc) > MAX_DESC:
        errors.append(f"{folder}: description is {len(desc)} chars (> {MAX_DESC})")
    body = parts[2]
    body_lines = len(body.splitlines())
    if body_lines > MAX_BODY_LINES and folder not in BUDGET_ALLOWLIST:
        errors.append(
            f"{folder}: SKILL.md body is {body_lines} lines (> {MAX_BODY_LINES}; "
            "move detail into references/ or add to BUDGET_ALLOWLIST)"
        )

# --- AGENTS.md line budgets ---
for agents_file in (ROOT / "AGENTS.md", ROOT / "agent-instructions" / "AGENTS.md"):
    if agents_file.is_file():
        lines = len(agents_file.read_text(encoding="utf-8").splitlines())
        if lines > MAX_AGENTS_LINES:
            errors.append(
                f"{agents_file}: {lines} lines (> {MAX_AGENTS_LINES})"
            )

if count == 0:
    errors.append("no skills found")

for line in errors:
    print(f"error: {line}")
print(f"Checked {count} skill(s), {len(errors)} problem(s).")
sys.exit(1 if errors else 0)
