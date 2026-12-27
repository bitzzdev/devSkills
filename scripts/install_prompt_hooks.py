#!/usr/bin/env python3
"""Install deterministic blocking hooks.

Git hooks (target workspace .git/hooks):
  pre-commit   -> devsk verify --staged
  commit-msg   -> lint_commit.py
  pre-push     -> block --force and direct prod pushes

Tool hooks (Codex / Claude Code settings) are documented in
agent-instructions/prompt-context.json:
  PreToolUse (Bash)      -> scripts/block_push.py
  PostToolUse (Edit/Write) -> human-writing/scripts/scan.py
  Stop                   -> devsk verify --changed
"""

import argparse
import os
import shutil
import stat
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

GIT_HOOKS = {
    "pre-commit": """#!/usr/bin/env bash
# Blocking pre-commit hook: run the deterministic devsk verify gate on staged changes.
set -euo pipefail
exec python3 "$(git rev-parse --show-toplevel)/scripts/verify.py" --staged
""",
    "commit-msg": """#!/usr/bin/env python3
# Blocking commit-msg hook: lint the commit message.
import sys
sys.exit(__import__("subprocess").run(
    ["python3", "$(git rev-parse --show-toplevel)/context-rich-commits/scripts/lint_commit.py", sys.argv[1]],
).returncode)
""",
    "pre-push": """#!/usr/bin/env bash
# Blocking pre-push hook: reject --force and direct prod pushes.
set -euo pipefail
while read -r local_ref local_sha remote_ref remote_url; do
  case "$remote_ref" in
    refs/heads/prod) echo "pre-push: direct prod push refused" >&2; exit 2 ;;
  esac
  case "$*" in
    *--force*|*-f*|*--force-with-lease*) echo "pre-push: force push refused" >&2; exit 2 ;;
  esac
done
""",
}


def install_git_hooks(target: Path, dry_run: bool) -> None:
    hooks_dir = target / ".git" / "hooks"
    if not hooks_dir.is_dir():
        print(f"no .git/hooks in {target}; skipping git hooks")
        return
    for name, body in GIT_HOOKS.items():
        dest = hooks_dir / name
        if dry_run:
            print(f"would write {dest}")
            continue
        dest.write_text(body, encoding="utf-8")
        dest.chmod(dest.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
        print(f"installed git hook: {dest}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--target", required=True, type=Path, help="workspace to install hooks into")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    target = args.target.expanduser().resolve()
    install_git_hooks(target, args.dry_run)
    print("Tool hooks are configured via agent-instructions/prompt-context.json")
    return 0


if __name__ == "__main__":
    sys.exit(main())
