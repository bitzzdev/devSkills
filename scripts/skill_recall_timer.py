#!/usr/bin/env python3
"""Flag when a session is due to reread its selected skills."""

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path
from uuid import uuid4

INTERVAL = 300
MAX_IDLE = 12 * 60 * 60
REMINDER = (
    "Skill recall is due. Re-read the saved routing decision and the complete "
    "instructions for the skills in use before continuing."
)


def session_dir(session: str) -> Path:
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_.-]{0,127}", session):
        raise ValueError("Use a session ID of 1 to 128 letters, digits, dots, underscores, or hyphens.")
    root = Path(tempfile.gettempdir()) / f"devsk-recall-{os.getuid()}"
    root.mkdir(mode=0o700, exist_ok=True)
    if root.is_symlink() or root.stat().st_uid != os.getuid() or root.stat().st_mode & 0o077:
        raise ValueError(f"Timer directory must be private: {root}")
    path = root / session
    path.mkdir(mode=0o700, exist_ok=True)
    if path.is_symlink():
        raise ValueError(f"Timer session cannot be a symlink: {path}")
    return path


def check(path: Path) -> bool:
    active = path / "active"
    try:
        token = active.read_text(encoding="ascii")
        os.utime(active)
        (path / f"due-{token}").unlink()
    except FileNotFoundError:
        return False
    return True


def start(path: Path, interval: int) -> None:
    active = path / "active"
    token = uuid4().hex
    try:
        with active.open("x", encoding="ascii") as stream:
            stream.write(token)
    except FileExistsError:
        return
    try:
        subprocess.Popen(
            [sys.executable, str(Path(__file__).resolve()), "_run", path.name, str(interval), token],
            stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
    except OSError:
        active.unlink(missing_ok=True)
        raise


def run(path: Path, interval: int, token: str) -> None:
    active = path / "active"
    due_at = time.monotonic() + interval
    while True:
        try:
            if active.read_text(encoding="ascii") != token:
                return
            idle = time.time() - active.stat().st_mtime
        except FileNotFoundError:
            return
        if idle >= MAX_IDLE:
            active.unlink(missing_ok=True)
            return
        remaining = due_at - time.monotonic()
        if remaining <= 0:
            (path / f"due-{token}").touch()
            due_at = time.monotonic() + interval
        time.sleep(min(5, max(0.05, due_at - time.monotonic())))


def hook(context: Path) -> None:
    payload = json.loads(context.read_text(encoding="utf-8"))
    try:
        request = json.load(sys.stdin)
        session = request.get("session_id") if isinstance(request, dict) else None
        if isinstance(session, str):
            path = session_dir(session)
            start(path, INTERVAL)
            payload["hookSpecificOutput"]["additionalContext"] += f" Timer session ID: {session}."
            if check(path):
                payload["hookSpecificOutput"]["additionalContext"] += " " + REMINDER
    except (OSError, ValueError) as error:
        print(f"Skill recall timer: {error}", file=sys.stderr)
    print(json.dumps(payload))


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("start", "check", "stop", "hook", "_run"))
    parser.add_argument("session")
    parser.add_argument("interval", nargs="?", type=int, default=INTERVAL)
    parser.add_argument("token", nargs="?")
    args = parser.parse_args()
    if args.action == "hook":
        hook(Path(args.session))
        return
    if args.interval <= 0:
        parser.error("interval must be positive")
    path = session_dir(args.session)
    if args.action == "start":
        start(path, args.interval)
    elif args.action == "check":
        if check(path):
            print(REMINDER)
    elif args.action == "stop":
        check(path)
        (path / "active").unlink(missing_ok=True)
    elif args.token:
        try:
            run(path, args.interval, args.token)
        finally:
            (path / f"due-{args.token}").unlink(missing_ok=True)


if __name__ == "__main__":
    main()
