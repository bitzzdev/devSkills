#!/usr/bin/env python3
"""devsk verify: deterministic pre-commit/pre-push blocking gate.

Runs:
1. human-writing/scripts/scan.py on changed files            (blocks emoji/dashes)
2. scripts/validate_skills.py                                (enforces skill budgets)
3. secret/credential pattern check on the staged diff        (blocks secrets)
4. context-rich-commits/scripts/lint_commit.py MSG           (commit-msg lint, optional)

Usage:
  python3 scripts/verify.py                    # check working tree changes
  python3 scripts/verify.py --staged           # check staged changes
  python3 scripts/verify.py --commit-msg MSG   # lint a commit message file
  python3 scripts/verify.py --all              # everything on staged changes
Exit non-zero on any violation (blocks the commit/push).
"""

import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SECRET_PATTERNS = [
    (r"github_pat_[A-Za-z0-9_]{20,}", "GitHub token"),
    (r"\bgh[pousr]_[A-Za-z0-9]{20,}", "GitHub token"),
    (r"\bsk-[A-Za-z0-9_-]{20,}", "API key"),
    (r"\bAKIA[0-9A-Z]{16}\b", "AWS access key"),
    (r"-----BEGIN [A-Z ]*PRIVATE KEY-----", "private key"),
    (r"(?i)\b(password|passwd|secret|api[_-]?key|token)\s*[=:]\s*\S{6,}", "credential assignment"),
]
import re


def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)


def workspace_root():
    result = run(["git", "rev-parse", "--show-toplevel"])
    return Path(result.stdout.strip()) if result.returncode == 0 else Path.cwd()


def changed_paths(workspace, staged):
    diff_cmd = ["git", "diff", "--cached", "--name-only"] if staged else ["git", "diff", "--name-only"]
    res = run(diff_cmd, cwd=workspace)
    if res.returncode != 0:
        return []
    return [l for l in res.stdout.splitlines() if l and (workspace / l).is_file()]


def scan_changed(workspace, staged):
    paths = changed_paths(workspace, staged)
    if not paths:
        return True
    res = run(["python3", str(ROOT / "human-writing/scripts/scan.py")] + paths, cwd=workspace)
    if res.returncode != 0:
        print(res.stdout)
        print(res.stderr, end="")
        return False
    if res.stdout.strip():
        print(res.stdout)
    return True


def check_secrets(workspace, staged):
    diff_cmd = ["git", "diff", "--cached"] if staged else ["git", "diff"]
    res = run(diff_cmd, cwd=workspace)
    if res.returncode != 0:
        print("error: could not read git diff", file=sys.stderr)
        return False
    found = False
    for i, line in enumerate(res.stdout.splitlines(), 1):
        if line.startswith(("+", "-")) and not line.startswith(("+++", "---")):
            for pat, name in SECRET_PATTERNS:
                if re.search(pat, line):
                    print(f"secret: {name} detected in diff line {i}")
                    found = True
    return not found


def validate_skills():
    res = run(["python3", str(ROOT / "scripts/validate_skills.py")], cwd=ROOT)
    if res.returncode != 0:
        print(res.stdout)
        print(res.stderr, end="")
        return False
    return True


def lint_commit(msg_file):
    res = run(["python3", str(ROOT / "context-rich-commits/scripts/lint_commit.py"), msg_file], cwd=ROOT)
    if res.returncode != 0:
        print(res.stdout)
        print(res.stderr, end="")
        return False
    return True


def main():
    args = sys.argv[1:]
    workspace = workspace_root()
    staged = "--staged" in args or "--all" in args
    commit_msg = None
    all_ = "--all" in args
    for a in args:
        if a == "--commit-msg" and len(args) > args.index(a) + 1:
            commit_msg = args[args.index(a) + 1]

    ok = True
    if commit_msg:
        ok &= lint_commit(commit_msg)
    if all_ or not commit_msg:
        ok &= scan_changed(workspace, staged)
        ok &= check_secrets(workspace, staged)
        # only run validate_skills inside the devSkills repo itself
        if workspace == ROOT and (ROOT / "AGENTS.md").exists():
            ok &= validate_skills()
    print("verify: OK" if ok else "verify: BLOCKED")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
