#!/usr/bin/env python3
"""Validate rules/ JSON files and AGENTS.md budget.

Checks that every rules/*.json is valid JSON with name and content fields,
and that AGENTS.md is within the line budget.
"""

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MAX_AGENTS_LINES = 200


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    errors = []

    rules_dir = ROOT / "rules"
    if not rules_dir.is_dir():
        errors.append("rules/ directory missing")
    else:
        for rule_json in sorted(rules_dir.glob("*.json")):
            try:
                data = json.loads(rule_json.read_text(encoding="utf-8"))
                if not isinstance(data, dict) or "name" not in data or "content" not in data:
                    errors.append(f"{rule_json.name}: missing name or content field")
            except json.JSONDecodeError as exc:
                errors.append(f"{rule_json.name}: invalid JSON ({exc})")

    if (ROOT / "AGENTS.md").is_file():
        lines = len((ROOT / "AGENTS.md").read_text(encoding="utf-8").splitlines())
        if lines > MAX_AGENTS_LINES:
            errors.append(f"AGENTS.md: {lines} lines (> {MAX_AGENTS_LINES})")

    if errors:
        for line in errors:
            print(f"error: {line}")
        return 1
    print("Rules and AGENTS.md validation passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
