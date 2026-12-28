#!/usr/bin/env python3
"""Install deterministic blocking hooks.

--source <prompt-context.json>
  Install tool hooks (Codex hooks.json, Claude Code settings.json) from the
  hook definitions in prompt-context.json:
    PreToolUse (Bash)      -> scripts/block_push.py
    PostToolUse (Edit/Write) -> human-writing/scripts/scan.py
    Stop                   -> devsk verify --changed

--target <workspace>
  Install git hooks into <workspace>/.git/hooks:
    pre-commit  -> devsk verify --staged
    commit-msg  -> lint_commit.py
    pre-push    -> block --force and direct prod pushes
"""

import argparse
import json
import os
import stat
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# Codex-compatible hooks: matcher must be a string, not an array.
# Split array matchers into separate entries per matcher value.
HOOKS = {
    "PreToolUse": [
        {"matcher": "Bash", "command": "devsk block-push", "on": ["stdin"]}
    ],
    "PostToolUse": [
        {"matcher": "Edit", "command": "devsk scan ${file}", "on": ["file"]},
        {"matcher": "Write", "command": "devsk scan ${file}", "on": ["file"]},
    ],
    "Stop": [
        {"command": "devsk verify --changed"}
    ],
    "UserPromptSubmit": [
        {"command": "devsk mcp notify", "on": ["stdin"]}
    ],
}

GIT_HOOKS = {
    "pre-commit": """#!/usr/bin/env bash
set -euo pipefail
exec python3 "$(git rev-parse --show-toplevel)/scripts/verify.py" --staged
""",
    "commit-msg": """#!/usr/bin/env python3
import subprocess, sys
sys.exit(subprocess.run(
    ["python3", "$(git rev-parse --show-toplevel)/context-rich-commits/scripts/lint_commit.py", sys.argv[1]],
).returncode)
""",
    "pre-push": """#!/usr/bin/env bash
set -euo pipefail
# Full verification gate before any push: scan, validate_skills, secret check,
# and commit-msg lint. Blocks the push if any rule is violated.
while read -r local_ref local_sha remote_ref remote_url; do
  case "$remote_ref" in refs/heads/prod)
    echo "pre-push: direct prod push refused; promote dev->pre-prod then human-verified prod" >&2; exit 2 ;;
  esac
  case "$ *" in *--force*|*-f*|*--force-with-lease*)
    echo "pre-push: force push refused; use a normal fast-forward push" >&2; exit 2 ;;
  esac
done
# Build must be passing and all rules followed before pushing.
if ! devsk pre-push; then
  echo "pre-push: verification gate failed; fix violations and retry" >&2
  exit 1
fi
""",
}


def install_tool_hooks(source: Path, dry_run: bool) -> None:
    data = json.loads(source.read_text(encoding="utf-8"))
    hooks = data.get("hooks", {})

    # Normalize hooks: split any array matchers into separate entries
    normalized = {}
    for hook_type, entries in hooks.items():
        normalized_entries = []
        for entry in entries:
            matcher = entry.get("matcher")
            if isinstance(matcher, list):
                for m in matcher:
                    new_entry = dict(entry)
                    new_entry["matcher"] = m
                    normalized_entries.append(new_entry)
            else:
                normalized_entries.append(entry)
        normalized[hook_type] = normalized_entries

    codex = Path(os.environ.get("CODEX_HOME") or Path.home() / ".codex").expanduser() / "hooks.json"
    claude = Path(os.environ.get("CLAUDE_CONFIG_DIR") or Path.home() / ".claude").expanduser() / "settings.json"

    for path in (codex, claude):
        existing = {}
        if path.exists():
            try:
                existing = json.loads(path.read_text(encoding="utf-8"))
            except (json.JSONDecodeError, ValueError):
                existing = {}
        if not isinstance(existing, dict):
            existing = {}
        existing["hooks"] = normalized
        if dry_run:
            print(f"Would install prompt hook in {path}")
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(json.dumps(existing, indent=2) + "\n", encoding="utf-8")
            print(f"installed tool hooks in {path}")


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
    parser.add_argument("--source", type=Path, help="prompt-context.json with hook definitions")
    parser.add_argument("--target", type=Path, help="workspace to install git hooks into")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    if not args.source and not args.target:
        parser.error("either --source or --target is required")
    if args.source:
        install_tool_hooks(args.source, args.dry_run)
    if args.target:
        target = args.target.expanduser().resolve()
        install_git_hooks(target, args.dry_run)
    return 0


if __name__ == "__main__":
    sys.exit(main())
