#!/usr/bin/env python3
"""Copy a lean shared-rule pointer into every client instruction template.

Tool files keep only genuine tool-specific syntax/hooks plus a one-block
pointer to AGENTS.md (canonical source: agent-instructions/AGENTS.md).
"""

import argparse
from pathlib import Path

from install_agent_instructions import BEGIN, END, FILES, template_parts

ROOT = Path(__file__).resolve().parents[1]
# POINTER ends at END (no trailing newline); callers add "\n" so that
# template_parts' suffix handling (the newline after END) round-trips.
POINTER = (
    f"{BEGIN}\n"
    "This workspace follows the rules in AGENTS.md (canonical source:\n"
    "agent-instructions/AGENTS.md). Read AGENTS.md first on every substantive\n"
    "task; skills load strictly on demand. No skill is always-on by name.\n"
    f"{END}"
)


def synchronize(source: Path, root_claude: Path, check: bool) -> list[Path]:
    targets = [source / name for name in FILES if name != "AGENTS.md"]
    targets.append(root_claude)
    stale = []
    for path in targets:
        original = path.read_text(encoding="utf-8") if path.exists() else ""
        if original and BEGIN in original and END in original:
            prefix, _, suffix = template_parts(original, str(path))
            updated = prefix + POINTER + suffix
        else:
            updated = POINTER + "\n"
        if original != updated:
            stale.append(path)
            if not check:
                path.write_text(updated, encoding="utf-8")
    return stale


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    stale = synchronize(ROOT / "agent-instructions", ROOT / "CLAUDE.md", args.check)
    if args.check and stale:
        for path in stale:
            print(f"Shared rules out of date: {path.relative_to(ROOT)}")
        raise SystemExit(1)
