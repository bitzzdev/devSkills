#!/usr/bin/env python3
"""devsk mcp - smart, configurable MCP server watcher.

The watcher is the parent orchestrator. On every prompt submit it runs:
  1. RECORD  - auto-captures recent shell command failures to the activity log
  2. WATCH   - scans activity log, cstate/progress.json ci_status, and commit
               messages for difficulties
  3. NOTIFY  - prints the active skill follow-up or the skill-check reminder

No persistent daemon is required between prompts; watch restarts fresh on each
submission. An optional background daemon (watch start|stop|status) is available
for continuous polling.

Usage:
  devsk mcp same-model always-on <harness>
  devsk mcp custom always-on <harness> --provider <p> --model <m> [--api-base <url>]
  devsk mcp same-model on-demand all
  devsk mcp status
  devsk mcp skill-followup
  devsk mcp watch                  # record + watch + notify (per-prompt orchestrator)
  devsk mcp watch start [--interval 10]
  devsk mcp watch stop
  devsk mcp watch status
  devsk mcp notify                 # alias for watch (per-prompt check)
  devsk mcp record --type <command|error|tool> [--command CMD] [--exit-code N]
                                  [--output TEXT] [--message TEXT] [--context TEXT]
                                  [--cwd PATH] [--tool NAME] [--file PATH]
                                  [--result TEXT] [--auto]

Harnesses: codex, claude, opencode, aider, kilo, pi, all
"""

import argparse
import json
import os
import signal
import subprocess
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA_HOME = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
DEVSK_HOME = DATA_HOME / "devsk"
MCP_DIR = DEVSK_HOME / "mcp"
CONFIG_FILE = MCP_DIR / "config.json"
SKILL_FOLLOWUP_FILE = MCP_DIR / "skill-followup.json"
WATCHER_LOG_FILE = MCP_DIR / "watcher.log"
WATCHER_PID_FILE = MCP_DIR / "watcher.pid"
ACTIVITY_LOG_FILE = MCP_DIR / "agent-activity.jsonl"
DEFAULT_INTERVAL = 10
ACTIVITY_WINDOW = 200

HARNESSES = {
    "codex": Path(os.environ.get("CODEX_HOME", Path.home() / ".codex")) / "config.toml",
    "claude": Path(os.environ.get("CLAUDE_CONFIG_DIR", Path.home() / ".claude")) / "settings.json",
    "opencode": Path(os.environ.get("OPENCODE_HOME", Path.home() / ".opencode")) / "config.json",
    "aider": Path.home() / ".aider.conf.yml",
    "kilo": Path.home() / ".kilo" / "config.json",
    "pi": Path.home() / ".pi" / "config.json",
}

MODES = ("always-on", "on-demand")
VARIANTS = ("same-model", "custom")

# (keywords, skill, reason). First matching keyword wins.
SKILL_MAP = [
    (("traceback", "segmentation fault", "panic:", "fatal error", "undefined reference", "segmentation violation"),
     "errorDocs",
     "Stack trace or crash detected in recent output. Search the exact error, open versioned docs, fix the root cause."),
    (("syntax error", "compile error", "build fail", "build failed", "make: ***", "error:", "warning: error"),
     "errorDocs",
     "Build/compile failure detected. Search the exact error, open versioned docs, fix the root cause."),
    (("test fail", "assertionerror", "expected but got", "tests failed"),
     "errorDocs",
     "Test failure detected. Search the exact error, open versioned docs, fix the root cause, add regression coverage."),
    (("ci", "github actions", "workflow", "pipeline"),
     "errorDocs",
     "CI/pipeline failure detected. Search the exact error, open versioned docs, fix the root cause, re-push to dev and re-watch CI until green."),
    (("permission denied", "access denied", "unauthorized", "403", "invalid token"),
     "credentialSafety",
     "Credential or access issue detected. Verify your identity and repository access before pushing."),
    (("deploy", "release", "production"),
     "deployChecklist",
     "Deploy/release activity detected. Run the deploy checklist before promoting."),
]


def ensure_mcp_dir():
    MCP_DIR.mkdir(parents=True, exist_ok=True)


def load_config():
    if CONFIG_FILE.exists():
        try:
            return json.loads(CONFIG_FILE.read_text(encoding="utf-8"))
        except (json.JSONDecodeError, OSError):
            return {}
    return {}


def save_config(cfg):
    ensure_mcp_dir()
    CONFIG_FILE.write_text(json.dumps(cfg, indent=2) + "\n", encoding="utf-8")


def set_followup(skill, reason):
    ensure_mcp_dir()
    SKILL_FOLLOWUP_FILE.write_text(
        json.dumps(
            {"skill": skill, "reason": reason, "at": datetime.now(timezone.utc).isoformat()},
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )


def clear_followup():
    if SKILL_FOLLOWUP_FILE.exists():
        SKILL_FOLLOWUP_FILE.unlink()


def load_followup():
    if SKILL_FOLLOWUP_FILE.exists():
        try:
            return json.loads(SKILL_FOLLOWUP_FILE.read_text(encoding="utf-8"))
        except (json.JSONDecodeError, OSError):
            return None
    return None


def log_watcher(msg):
    ensure_mcp_dir()
    with WATCHER_LOG_FILE.open("a", encoding="utf-8") as f:
        f.write(f"{datetime.now(timezone.utc).isoformat()} {msg}\n")


def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)


def _now():
    return datetime.now(timezone.utc).isoformat()


# ---------------------------------------------------------------------------
# RECORD: record agent activity to the activity log
# ---------------------------------------------------------------------------

def cmd_record(args):
    """Record an agent activity to the activity log.

    With --auto, scans recent shell history for commands and records them so
    the watcher can detect difficulties without manual input.
    """
    ensure_mcp_dir()
    if getattr(args, "auto", False):
        # Dedupe: only record commands not already in the activity log
        existing_cmds = set()
        try:
            for line in _read_activity_lines(limit=500):
                try:
                    obj = json.loads(line)
                    if obj.get("type") == "command":
                        existing_cmds.add(obj.get("command", ""))
                except (json.JSONDecodeError, ValueError):
                    continue
        except OSError:
            pass
        recorded = 0
        for cmd, _when in read_recent_commands(limit=20):
            if cmd in existing_cmds:
                continue
            entry = {
                "ts": _now(),
                "type": "command",
                "command": cmd,
                "exit_code": -1,
                "output": "",
                "cwd": str(Path.cwd()),
                "source": "shell_history",
            }
            existing_cmds.add(cmd)
            with ACTIVITY_LOG_FILE.open("a", encoding="utf-8") as f:
                f.write(json.dumps(entry) + "\n")
            recorded += 1
        print(f"record: auto-captured {recorded} shell history commands")
        return 0
    entry = {"ts": _now(), "type": args.type}
    if args.type == "command":
        entry["command"] = args.command
        entry["exit_code"] = args.exit_code
        entry["output"] = args.output or ""
        entry["cwd"] = args.cwd or str(Path.cwd())
    elif args.type == "error":
        entry["message"] = args.message
        entry["context"] = args.context or ""
    elif args.type == "tool":
        entry["tool"] = args.tool
        entry["file"] = args.file or ""
        entry["result"] = args.result or ""
    else:
        print(f"unknown type: {args.type} (expected command|error|tool)", file=sys.stderr)
        return 2
    with ACTIVITY_LOG_FILE.open("a", encoding="utf-8") as f:
        f.write(json.dumps(entry) + "\n")
    print(f"record: recorded {args.type} activity")
    return 0


def _read_activity_lines(limit=ACTIVITY_WINDOW):
    if not ACTIVITY_LOG_FILE.exists():
        return []
    lines = ACTIVITY_LOG_FILE.read_text(encoding="utf-8").splitlines()
    return lines[-limit:]


def _parse_activity(lines):
    entries = []
    for line in lines:
        try:
            entries.append(json.loads(line))
        except (json.JSONDecodeError, ValueError):
            continue
    return entries


# ---------------------------------------------------------------------------
# Shell history reading
# ---------------------------------------------------------------------------

def _shell_history_files():
    home = Path.home()
    candidates = [
        home / ".bash_history",
        home / ".zsh_history",
        home / ".local/share/fish/fish_history",
    ]
    return [p for p in candidates if p.exists()]


def _read_fish_history(path):
    entries = []
    try:
        raw = path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return entries
    for line in raw.splitlines():
        line = line.strip()
        if not line:
            continue
        try:
            obj = json.loads(line)
        except (json.JSONDecodeError, ValueError):
            continue
        cmd = obj.get("command", "")
        when = obj.get("entered", "")
        entries.append((cmd, when))
    return entries


def _read_plain_history(path):
    entries = []
    try:
        lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    except OSError:
        return entries
    for line in lines:
        line = line.strip()
        if line and not line.startswith("#"):
            entries.append((line, ""))
    return entries


def read_recent_commands(limit=80):
    """Return list of (command, timestamp) from shell history, most recent last."""
    all_cmds = []
    for path in _shell_history_files():
        try:
            if "fish" in str(path):
                all_cmds.extend(_read_fish_history(path))
            else:
                all_cmds.extend(_read_plain_history(path))
        except OSError:
            continue
    seen = set()
    uniq = []
    for cmd, when in all_cmds:
        if cmd not in seen:
            seen.add(cmd)
            uniq.append((cmd, when))
    return uniq[-limit:]


# ---------------------------------------------------------------------------
# WATCH: smarter difficulty detection
# ---------------------------------------------------------------------------

def _match_skill(text):
    text_lower = text.lower()
    for keywords, skill, reason in SKILL_MAP:
        for kw in keywords:
            if kw in text_lower:
                return skill, reason
    return None, None


def detect_difficulty_from_activity(entries):
    """Scan recent activity entries for signs the agent is stuck / build not passing.

    Only confirmed non-zero exit codes (not -1 unknown from shell history)
    count as failures. Shell-history entries are recorded for context but do
    not themselves trigger detection unless their output matches an error pattern.
    """
    if not entries:
        return None
    recent_errors = []
    recent_commands = []  # all command entries in order
    recent_failed_cmds = []
    for e in entries:
        t = e.get("type")
        if t == "error":
            recent_errors.append(e.get("message", ""))
        elif t == "command":
            recent_commands.append(e)
            exit_code = e.get("exit_code", 0)
            output = e.get("output", "") or ""
            cmd = e.get("command", "")
            source = e.get("source", "")
            # Only treat confirmed non-zero exits as failures (-1 = unknown from shell history)
            if exit_code != 0 and exit_code != -1:
                recent_failed_cmds.append((cmd, output))
            # For unknown exit codes, check if output contains error keywords
            elif exit_code == -1 and output:
                blob = cmd + "\n" + output
                skill, _ = _match_skill(blob)
                if skill:
                    recent_errors.append(blob)
    combined = []
    combined.extend(recent_errors)
    for cmd, output in recent_failed_cmds:
        combined.append(cmd)
        combined.append(output)
    if not combined:
        return None
    # Prioritize the most recent confirmed command: if it succeeded (exit 0),
    # the previous difficulty is considered resolved. Skip shell-history
    # entries (exit_code == -1) for this resolution check.
    confirmed_commands = [e for e in recent_commands if e.get("exit_code", 0) != -1]
    if confirmed_commands:
        last_cmd = confirmed_commands[-1]
        if last_cmd.get("exit_code", 0) == 0:
            return None
    # Any confirmed non-zero exit code means the build/command is not passing.
    failed = recent_failed_cmds[-1]
    blob = failed[0] + "\n" + failed[1]
    skill, reason = _match_skill(blob)
    if skill:
        return skill, reason
    return (
        "errorDocs",
        f"Command failed with non-zero exit code: {failed[0]}. "
        "Search the exact error, open versioned docs, fix the root cause, "
        "then re-run until green before pushing.",
    )


def detect_difficulty(workspace: Path):
    """Return (skill, reason) if a difficulty is detected, else None.

    Sources (checked in order):
      1. Activity log (main agent's command outputs, tool results, errors)
      2. cstate/progress.json ci_status
      3. Most recent commit message
    """
    # 1. Activity log (agent's actual responses)
    entries = _parse_activity(_read_activity_lines())
    result = detect_difficulty_from_activity(entries)
    if result:
        return result

    # 2. CI status
    progress = workspace / "cstate" / "progress.json"
    if progress.exists():
        try:
            data = json.loads(progress.read_text(encoding="utf-8"))
        except (json.JSONDecodeError, OSError):
            data = {}
        ci = str(data.get("ci_status", "")).lower()
        if ci in ("red", "failing", "failed", "broken"):
            return (
                "errorDocs",
                "CI is red on dev. Search the exact error, open versioned docs, "
                "fix the root cause, re-push to dev and re-watch CI until green.",
            )
        if ci == "green":
            return None

    # 3. Commit message fallback
    git_dir = workspace / ".git"
    if git_dir.exists():
        res = run(["git", "log", "-1", "--pretty=%B"], cwd=workspace)
        msg = res.stdout.lower()
        for kw in (
            "build fail",
            "compile error",
            "syntax error",
            "traceback",
            "test fail",
            "ci fail",
            "error:",
        ):
            if kw in msg:
                return (
                    "errorDocs",
                    f"Recent commit indicates a failure ({kw}). Search the exact error, "
                    "open versioned docs and fix the root cause.",
                )
    return None


# ---------------------------------------------------------------------------
# NOTIFY: print follow-up or reminder
# ---------------------------------------------------------------------------

def cmd_notify():
    """Print a prominent skill follow-up notification for the main agent.

    Output is designed to be injected into the AI response so the user can
    clearly see what difficulty was detected and which skill to use.
    """
    fup = load_followup()
    if fup:
        print()
        print("=" * 60)
        print("DEVSK WATCHER DETECTED A DIFFICULTY")
        print("=" * 60)
        print(f"Skill to use: {fup.get('skill')}")
        print(f"Reason: {fup.get('reason')}")
        print(f"Action: Run  devsk skill {fup.get('skill')}")
        print(f"Detected at: {fup.get('at')}")
        print("=" * 60)
        print()
    else:
        print()
        print("-" * 60)
        print("DEVSK WATCHER: No difficulty detected.")
        print("Reminder: Read AGENTS.md first. Run devsk skill suggest '<your task description>'")
        print("to get skill recommendations, then load the matching skills/<name>.json.")
        print("-" * 60)
        print()
    return 0


# ---------------------------------------------------------------------------
# WATCH parent orchestrator: record + watch + notify (per-prompt)
# ---------------------------------------------------------------------------

def cmd_watch(argv):
    """watch is the parent orchestrator.

    With no subcommand: runs a continuous foreground watcher loop that fires
    on every UserPromptSubmit hook. It records shell history, then polls
    (record -> watch -> notify) every interval, notifying immediately on
    detection. Runs until interrupted (SIGINT/SIGTERM) — i.e. when the main
    agent stops the prompt. Restarts fresh on the next prompt submit.
    With start|stop|status: manages the optional background daemon.
    """
    if not argv:
        # Per-prompt continuous watcher loop
        # 1. RECORD: auto-capture recent shell history once at start
        class _AutoArgs:
            auto = True
        cmd_record(_AutoArgs())

        cfg = load_config()
        interval = cfg.get("interval", DEFAULT_INTERVAL)
        print(f"=== devsk mcp watch active (polls every {interval}s) ===")
        print("Press Ctrl-C or end the prompt to stop the watcher.")
        try:
            while True:
                # 2. WATCH: full per-prompt detection
                difficulty = detect_difficulty(Path.cwd())
                if difficulty:
                    skill, reason = difficulty
                    set_followup(skill, reason)
                    print()
                    print("=" * 60)
                    print("DEVSK WATCHER DETECTED A DIFFICULTY")
                    print("=" * 60)
                    print(f"Skill to use: {skill}")
                    print(f"Reason: {reason}")
                    print(f"Action: Run  devsk skill {skill}")
                    print("=" * 60)
                    print()
                else:
                    clear_followup()
                time.sleep(interval)
        except KeyboardInterrupt:
            print("\n=== devsk mcp watch stopped ===")
            return 0

    sub = argv[0]
    rest = argv[1:]
    if sub == "start":
        return cmd_watch_start(rest)
    if sub == "stop":
        return cmd_watch_stop()
    if sub == "status":
        return cmd_watch_status()
    print(f"unknown watch subcommand: {sub} (expected start|stop|status)", file=sys.stderr)
    return 2


def cmd_watch_start(rest):
    interval = DEFAULT_INTERVAL
    i = 0
    while i < len(rest):
        if rest[i] == "--interval" and i + 1 < len(rest):
            try:
                interval = int(rest[i + 1])
            except ValueError:
                print(f"invalid interval: {rest[i + 1]}", file=sys.stderr)
                return 2
            i += 2
        else:
            i += 1
    if is_running():
        print("watcher already running")
        return 0
    cfg = load_config()
    workspace = Path(cfg.get("watched_workspace", str(Path.cwd()))).expanduser()
    cfg["watched_workspace"] = str(workspace)
    cfg["interval"] = interval
    save_config(cfg)

    pid = os.fork()
    if pid > 0:
        time.sleep(0.6)
        if is_running():
            print(f"watcher started (pid {pid}) watching {workspace} every {interval}s")
            print("Logs: ~/.local/share/devsk/mcp/watcher.log")
            return 0
        print("watcher failed to start; see ~/.local/share/devsk/mcp/watcher.log", file=sys.stderr)
        return 1

    try:
        os.setsid()
    except OSError:
        pass
    devnull = os.open(os.devnull, os.O_RDWR)
    os.dup2(devnull, 0)
    log_fd = os.open(str(WATCHER_LOG_FILE), os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o644)
    os.dup2(log_fd, 1)
    os.dup2(log_fd, 2)
    try:
        os.close(devnull)
        os.close(log_fd)
    except OSError:
        pass

    write_pid()
    try:
        watch_loop(interval, workspace)
    except KeyboardInterrupt:
        pass
    finally:
        remove_pid()
    os._exit(0)


def cmd_watch_stop():
    if not WATCHER_PID_FILE.exists():
        print("watcher not running")
        return 0
    try:
        pid = int(WATCHER_PID_FILE.read_text(encoding="utf-8").strip())
    except (ValueError, OSError):
        remove_pid()
        print("watcher not running")
        return 0
    try:
        os.kill(pid, signal.SIGTERM)
        print(f"watcher stopped (pid {pid})")
    except ProcessLookupError:
        print("watcher not running")
    except PermissionError as exc:
        print(f"could not stop watcher: {exc}", file=sys.stderr)
        return 1
    remove_pid()
    return 0


def cmd_watch_status():
    cfg = load_config()
    if is_running():
        pid = int(WATCHER_PID_FILE.read_text(encoding="utf-8").strip())
        print(f"watcher running (pid {pid})")
        print(f"enabled: {cfg.get('enabled', False)}")
        print(f"mode: {cfg.get('mode', 'off')}")
        print(f"interval: {cfg.get('interval', DEFAULT_INTERVAL)}s")
        print(f"workspace: {cfg.get('watched_workspace', 'cwd')}")
        fup = load_followup()
        if fup:
            print(f"follow-up: {fup.get('skill')} - {fup.get('reason')}")
        else:
            print("follow-up: none")
        try:
            n = len(_read_activity_lines())
            print(f"activity entries scanned: {n}")
        except OSError:
            pass
        return 0
    print("watcher not running")
    return 0


def is_running():
    if not WATCHER_PID_FILE.exists():
        return False
    try:
        pid = int(WATCHER_PID_FILE.read_text(encoding="utf-8").strip())
    except (ValueError, OSError):
        return False
    try:
        os.kill(pid, 0)
        return True
    except ProcessLookupError:
        return False
    except PermissionError:
        return True


def write_pid():
    WATCHER_PID_FILE.write_text(str(os.getpid()) + "\n", encoding="utf-8")


def remove_pid():
    try:
        WATCHER_PID_FILE.unlink()
    except FileNotFoundError:
        pass


def watch_loop(interval, workspace):
    log_watcher(f"watcher started for workspace={workspace} interval={interval}s")
    while True:
        try:
            cfg = load_config()
            if not cfg.get("enabled", False):
                time.sleep(interval)
                continue
            if cfg.get("mode") == "on-demand":
                time.sleep(interval)
                continue
            difficulty = detect_difficulty(workspace)
            if difficulty:
                skill, reason = difficulty
                existing = load_followup()
                if not existing or existing.get("skill") != skill:
                    set_followup(skill, reason)
                    log_watcher(f"follow-up set: {skill} -> {reason}")
            else:
                fup = load_followup()
                if fup:
                    clear_followup()
                    log_watcher("follow-up cleared (no active difficulty)")
        except Exception as exc:  # keep the daemon alive
            log_watcher(f"watcher error: {exc}")
        time.sleep(interval)


# ---------------------------------------------------------------------------
# Install / status / skill-followup commands
# ---------------------------------------------------------------------------

def _load_toml(path: Path):
    try:
        import tomllib
        raw = path.read_bytes()
        import re

        def _repl(m):
            key = m.group(1)
            if not (key.startswith(b'"') and key.endswith(b'"')):
                return f'[projects."{key.decode()}"]'.encode()
            return m.group(0)

        fixed = re.sub(rb"\[projects\.([^\]]+)\]", _repl, raw)
        return tomllib.loads(fixed.decode("utf-8"))
    except ImportError:
        pass
    try:
        import toml
        return toml.load(str(path))
    except ImportError:
        pass
    try:
        import tomli
        with path.open("rb") as f:
            return tomli.load(f)
    except ImportError:
        pass
    return None


def _dump_toml(data: dict) -> str:
    try:
        import tomli_w
        return tomli_w.dumps(data)
    except ImportError:
        pass
    lines = []

    def emit_table(table, prefix=""):
        for key, value in table.items():
            full_key = f"{prefix}.{key}" if prefix else key
            display_key = key
            if key.startswith("/") or "/" in key or " " in key or (
                "." in key and not key.replace(".", "").isdigit()
            ):
                display_key = f'"{key}"'
            full_display = f"{prefix}.{display_key}" if prefix else display_key
            if isinstance(value, dict):
                lines.append(f"[{full_display}]")
                emit_table(value, full_key)
            elif isinstance(value, bool):
                lines.append(f'{display_key} = {"true" if value else "false"}')
            elif isinstance(value, int):
                lines.append(f'{display_key} = {value}')
            elif isinstance(value, float):
                lines.append(f'{display_key} = {value}')
            elif isinstance(value, list):
                items = []
                for item in value:
                    if isinstance(item, str):
                        escaped = item.replace("\\", "\\\\").replace('"', '\\"')
                        items.append(f'"{escaped}"')
                    else:
                        items.append(str(item))
                lines.append(f'{display_key} = [{", ".join(items)}]')
            else:
                escaped = str(value).replace("\\", "\\\\").replace('"', '\\"')
                lines.append(f'{display_key} = "{escaped}"')

    emit_table(data)
    return "\n".join(lines) + "\n"


def cmd_install(variant, mode, harness, provider, model, api_base):
    cfg = load_config()
    enabled_harnesses = set(cfg.get("harnesses", []))
    targets = list(HARNESSES.keys()) if harness == "all" else [harness]

    entry = {
        "enabled": True,
        "mode": mode,
        "variant": variant,
        "provider": provider,
        "model": model,
        "api_base": api_base,
        "skill_followup": True,
    }

    for h in targets:
        path = HARNESSES.get(h)
        if not path:
            print(f"unsupported harness: {h}", file=sys.stderr)
            continue
        path.parent.mkdir(parents=True, exist_ok=True)

        suffix = path.suffix.lower()

        if suffix == ".toml":
            data = _load_toml(path) if path.exists() else {}
            if not isinstance(data, dict):
                data = {}
            data["devsk_mcp"] = entry
            content = _dump_toml(data)
            path.write_text(content, encoding="utf-8")
            print(
                f"Installed MCP watcher for {h} at {path} (TOML preserved, variant={variant}, mode={mode})"
            )
        elif suffix in (".json",):
            existing = {}
            if path.exists():
                try:
                    existing = json.loads(path.read_text(encoding="utf-8"))
                except (json.JSONDecodeError, OSError):
                    existing = {}
            if not isinstance(existing, dict):
                existing = {}
            existing["devsk_mcp"] = entry
            path.write_text(json.dumps(existing, indent=2) + "\n", encoding="utf-8")
            print(
                f"Installed MCP watcher for {h} at {path} (JSON merged, variant={variant}, mode={mode})"
            )
        elif suffix in (".yml", ".yaml"):
            try:
                import yaml
                existing = {}
                if path.exists():
                    with path.open("r", encoding="utf-8") as f:
                        loaded = yaml.safe_load(f)
                    if isinstance(loaded, dict):
                        existing = loaded
                existing["devsk_mcp"] = entry
                with path.open("w", encoding="utf-8") as f:
                    yaml.safe_dump(existing, f, default_flow_style=False, sort_keys=False)
                print(
                    f"Installed MCP watcher for {h} at {path} (YAML merged, variant={variant}, mode={mode})"
                )
            except ImportError:
                existing_text = path.read_text(encoding="utf-8") if path.exists() else ""
                block = "\ndevsk_mcp:\n"
                for k, v in entry.items():
                    if isinstance(v, bool):
                        block += f"  {k}: {'true' if v else 'false'}\n"
                    elif isinstance(v, int):
                        block += f"  {k}: {v}\n"
                    else:
                        block += f'  {k}: "{v}"\n'
                path.write_text(existing_text.rstrip() + block + "\n", encoding="utf-8")
                print(
                    f"Installed MCP watcher for {h} at {path} (YAML appended, variant={variant}, mode={mode})"
                )
        else:
            existing_text = path.read_text(encoding="utf-8") if path.exists() else ""
            path.write_text(
                existing_text.rstrip() + "\n# devsk_mcp: " + json.dumps(entry) + "\n",
                encoding="utf-8",
            )
            print(
                f"Installed MCP watcher for {h} at {path} (appended block, variant={variant}, mode={mode})"
            )

        enabled_harnesses.add(h)

    cfg["enabled"] = True
    cfg["mode"] = mode
    cfg["variant"] = variant
    cfg["provider"] = provider
    cfg["model"] = model
    cfg["api_base"] = api_base
    cfg["harnesses"] = sorted(enabled_harnesses)
    save_config(cfg)
    print(f"MCP watcher config saved to {CONFIG_FILE}")
    return 0


def cmd_status():
    cfg = load_config()
    print(f"enabled: {cfg.get('enabled', False)}")
    print(f"mode: {cfg.get('mode', 'off')}")
    print(f"variant: {cfg.get('variant', 'off')}")
    print(f"provider: {cfg.get('provider', 'same-as-main')}")
    print(f"model: {cfg.get('model', 'same-as-main')}")
    print(f"api_base: {cfg.get('api_base', 'default')}")
    print(f"harnesses: {', '.join(cfg.get('harnesses', [])) or 'none'}")
    fup = load_followup()
    if fup:
        print(f"skill follow-up: {fup.get('skill')} - {fup.get('reason')}")
    else:
        print("skill follow-up: none")
    return 0


def cmd_skill_followup():
    fup = load_followup()
    if fup:
        print(f"{fup.get('skill')}: {fup.get('reason')}")
        return 0
    print("No active skill follow-up.")
    return 0


def main():
    if len(sys.argv) < 2:
        print("Usage: mcp_watcher.py <same-model|custom> <always-on|on-demand> <harness> [--provider X --model Y --api-base Z]")
        print("       mcp_watcher.py status")
        print("       mcp_watcher.py skill-followup")
        print("       mcp_watcher.py watch              (continuous foreground watcher: record+watch+notify loop)")
        print("       mcp_matcher.py watch start [--interval 10] | stop | status")
        print("       mcp_watcher.py notify             (alias for watch)")
        print("       mcp_watcher.py record --type <command|error|tool> [--auto]")
        return 2

    command = sys.argv[1]

    if command == "status":
        return cmd_status()
    if command == "skill-followup":
        return cmd_skill_followup()
    if command == "notify":
        return cmd_notify()
    if command == "watch":
        return cmd_watch(sys.argv[2:])
    if command == "record":
        parser = argparse.ArgumentParser(description="Record agent activity for the watcher")
        parser.add_argument("--type", required=True, choices=["command", "error", "tool"])
        parser.add_argument("--command", default="")
        parser.add_argument("--exit-code", type=int, default=0)
        parser.add_argument("--output", default="")
        parser.add_argument("--message", default="")
        parser.add_argument("--context", default="")
        parser.add_argument("--cwd", default="")
        parser.add_argument("--tool", default="")
        parser.add_argument("--file", default="")
        parser.add_argument("--result", default="")
        parser.add_argument("--auto", action="store_true", help="auto-capture recent shell history")
        args = parser.parse_args(sys.argv[2:])
        return cmd_record(args)

    if command not in VARIANTS:
        print(f"unknown variant: {command} (expected {VARIANTS})", file=sys.stderr)
        return 2
    variant = command

    if len(sys.argv) < 3:
        print("missing mode (always-on|on-demand)", file=sys.stderr)
        return 2
    mode = sys.argv[2]
    if mode not in MODES:
        print(f"unknown mode: {mode} (expected {MODES})", file=sys.stderr)
        return 2

    if len(sys.argv) < 4:
        print("missing harness (codex|claude|opencode|aider|kilo|pi|all)", file=sys.stderr)
        return 2
    harness = sys.argv[3]

    provider = "same-as-main"
    model = "same-as-main"
    api_base = "default"
    remaining = sys.argv[4:]
    i = 0
    while i < len(remaining):
        if remaining[i] == "--provider" and i + 1 < len(remaining):
            provider = remaining[i + 1]
            i += 2
        elif remaining[i] == "--model" and i + 1 < len(remaining):
            model = remaining[i + 1]
            i += 2
        elif remaining[i] == "--api-base" and i + 1 < len(remaining):
            api_base = remaining[i + 1]
            i += 2
        else:
            i += 1

    if variant == "custom" and provider == "same-as-main":
        print("--provider is required for custom variant", file=sys.stderr)
        return 2

    return cmd_install(variant, mode, harness, provider, model, api_base)


if __name__ == "__main__":
    sys.exit(main())
