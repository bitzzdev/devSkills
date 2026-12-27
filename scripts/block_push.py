#!/usr/bin/env python3
"""PreToolUse Bash hook: block force pushes, direct prod pushes, and secret commits.

Exit code 2 with a one-line fix message blocks the tool call.
"""

import re
import sys

SECRET = re.compile(
    r"github_pat_[A-Za-z0-9_]{20,}|\bgh[pousr]_[A-Za-z0-9]{20,}"
    r"|\bsk-[A-Za-z0-9_-]{20,}|\bAKIA[0-9A-Z]{16}\b"
    r"|-----BEGIN [A-Z ]*PRIVATE KEY-----",
)

def main():
    text = sys.stdin.read()
    # Block git push --force / force-with-lease
    if re.search(r"\bgit\s+push\b.*\b(--force|-f|--force-with-lease)\b", text):
        print("blocked: force push refused; use a normal fast-forward push", file=sys.stderr)
        return 2
    # Block direct push to prod branch
    if re.search(r"\bgit\s+push\b.*\bprod\b", text):
        print("blocked: direct prod push refused; promote dev->pre-prod then human-verified prod", file=sys.stderr)
        return 2
    # Block secrets in command text
    if SECRET.search(text):
        print("blocked: secret/credential detected in command; remove it first", file=sys.stderr)
        return 2
    return 0

if __name__ == "__main__":
    sys.exit(main())
