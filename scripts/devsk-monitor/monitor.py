#!/usr/bin/env python3
"""devsk sub-engine monitor.

Runs in the background while the agent container is active.
Monitors the agent's activity for skill compliance:
  - Detects when the agent runs commands that violate skills
  - Uses a separate model (from the configured provider) to watch the main agent
  - Sends notifications when skills are not being followed
  - Can stop the agent if violations persist

Usage:
  python3 monitor.py --agent codex --provider openrouter --model openrouter/auto \
    --api-key KEY --base-url URL --skill-repo /path/to/skills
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

DATA_HOME = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
DEVSK_HOME = DATA_HOME / "devsk"
MONITOR_DIR = DEVSK_HOME / "monitor"
SKILL_FOLLOWUP_FILE = DEVSK_HOME / "mcp" / "skill-followup.json"
MONITOR_LOG_FILE = MONITOR_DIR / "monitor.log"
STOP_FILE = MONITOR_DIR / "stop.flag"
VIOLATIONS_FILE = MONITOR_DIR / "violations.json"

POLL_INTERVAL = 5  # seconds


def ensure_dirs():
    MONITOR_DIR.mkdir(parents=True, exist_ok=True)


def log(msg):
    ensure_dirs()
    ts = datetime.now(timezone.utc).isoformat()
    with MONITOR_LOG_FILE.open("a", encoding="utf-8") as f:
        f.write(f"{ts} {msg}\n")
    print(f"[monitor] {msg}", flush=True)


def set_followup(skill, reason):
    mcp_dir = DEVSK_HOME / "mcp"
    mcp_dir.mkdir(parents=True, exist_ok=True)
    SKILL_FOLLOWUP_FILE.write_text(
        json.dumps(
            {"skill": skill, "reason": reason, "at": datetime.now(timezone.utc).isoformat()},
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )


def clear_followup():
    try:
        SKILL_FOLLOWUP_FILE.unlink()
    except FileNotFoundError:
        pass


def record_violation(skill, reason, severity="warning"):
    ensure_dirs()
    violations = []
    if VIOLATIONS_FILE.exists():
        try:
            violations = json.loads(VIOLATIONS_FILE.read_text(encoding="utf-8"))
        except (json.JSONDecodeError, OSError):
            violations = []
    violations.append({
        "skill": skill,
        "reason": reason,
        "severity": severity,
        "at": datetime.now(timezone.utc).isoformat(),
    })
    # Keep only last 100
    violations = violations[-100:]
    VIOLATIONS_FILE.write_text(json.dumps(violations, indent=2) + "\n", encoding="utf-8")


def should_stop():
    return STOP_FILE.exists()


def read_activity():
    """Read recent agent activity from multiple sources."""
    activity = {
        "commands": [],
        "files_edited": [],
        "errors": [],
    }

    # Read MCP activity log
    activity_log = DEVSK_HOME / "mcp" / "agent-activity.jsonl"
    if activity_log.exists():
        try:
            lines = activity_log.read_text(encoding="utf-8").splitlines()[-50:]
            for line in lines:
                try:
                    entry = json.loads(line)
                    if entry.get("type") == "command":
                        activity["commands"].append(entry)
                    elif entry.get("type") == "error":
                        activity["errors"].append(entry)
                except (json.JSONDecodeError, ValueError):
                    continue
        except OSError:
            pass

    return activity


def check_skill_compliance(activity, provider, model, api_key, base_url):
    """Use the sub-engine model to check if the agent is following skills."""
    if not activity["commands"] and not activity["errors"]:
        return None  # No activity to check

    # Build a prompt for the sub-agent model
    recent_commands = activity["commands"][-10:]
    recent_errors = activity["errors"][-5:]

    prompt = f"""You are a skill compliance monitor for a coding agent.

The main agent is running inside a devsk container. Your job is to check if the main agent
is following the skills defined in the skills repository.

Recent commands run by the main agent:
{json.dumps(recent_commands, indent=2)}

Recent errors detected:
{json.dumps(recent_errors, indent=2)}

Check for these violations:
1. Is the agent running build/test commands without checking results?
2. Is the agent pushing to prod without CI green?
3. Is the agent committing without running devsk verify?
4. Is the agent ignoring errorDocs when build fails?
5. Is the agent pushing secrets/credentials?

If you detect a violation, respond with:
VIOLATION: <skill_name> | <reason> | <severity: warning|critical>

If no violation, respond with:
OK

Be concise. Only report actual violations, not hypothetical ones."""

    # Call the provider API
    try:
        result = call_provider_api(prompt, provider, model, api_key, base_url)
        return result
    except Exception as exc:
        log(f"Sub-engine model call failed: {exc}")
        return None


def call_provider_api(prompt, provider, model, api_key, base_url):
    """Call the LLM provider API for the sub-engine model."""
    import urllib.request

    # Build provider-specific request
    if provider == "openrouter":
        url = f"{base_url.rstrip('/')}/chat/completions"
        headers = {
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
            "HTTP-Referer": "https://devsk.local",
            "X-Title": "devsk-monitor",
        }
        body = {
            "model": model,
            "messages": [{"role": "user", "content": prompt}],
            "max_tokens": 200,
            "temperature": 0.1,
        }
    elif provider == "freegateway":
        url = f"{base_url.rstrip('/')}/chat/completions"
        headers = {
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
        }
        body = {
            "model": model,
            "messages": [{"role": "user", "content": prompt}],
            "max_tokens": 200,
            "temperature": 0.1,
        }
    elif provider == "nvidia":
        url = f"{base_url.rstrip('/')}/chat/completions"
        headers = {
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
        }
        body = {
            "model": model,
            "messages": [{"role": "user", "content": prompt}],
            "max_tokens": 200,
            "temperature": 0.1,
        }
    else:  # custom
        url = f"{base_url.rstrip('/')}/chat/completions"
        headers = {
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
        }
        body = {
            "model": model,
            "messages": [{"role": "user", "content": prompt}],
            "max_tokens": 200,
            "temperature": 0.1,
        }

    data = json.dumps(body).encode("utf-8")
    req = urllib.request.Request(url, data=data, headers=headers, method="POST")

    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            result = json.loads(resp.read().decode("utf-8"))
            return result.get("choices", [{}])[0].get("message", {}).get("content", "")
    except Exception as exc:
        log(f"API call failed: {exc}")
        return None


def parse_violation(response):
    """Parse the sub-engine model's response for violations."""
    if not response:
        return None
    response = response.strip()
    if response == "OK" or "OK" in response and "VIOLATION" not in response:
        return None
    if "VIOLATION:" in response:
        parts = response.split("VIOLATION:", 1)[1].strip()
        # Parse: skill | reason | severity
        subparts = [p.strip() for p in parts.split("|")]
        skill = subparts[0] if subparts else "errorDocs"
        reason = subparts[1] if len(subparts) > 1 else "Agent not following skills"
        severity = subparts[2] if len(subparts) > 2 else "warning"
        return (skill, reason, severity)
    return None


def main():
    parser = argparse.ArgumentParser(description="devsk sub-engine monitor")
    parser.add_argument("--agent", required=True, help="Agent name being monitored")
    parser.add_argument("--provider", required=True, help="LLM provider")
    parser.add_argument("--model", required=True, help="Model name for sub-agent")
    parser.add_argument("--api-key", required=True, help="API key")
    parser.add_argument("--base-url", required=True, help="API base URL")
    parser.add_argument("--skill-repo", required=True, help="Path to skills repo")
    args = parser.parse_args()

    ensure_dirs()
    log(f"Sub-engine monitor started for agent={args.agent} provider={args.provider} model={args.model}")

    violation_count = 0
    last_activity_count = 0

    try:
        while True:
            if should_stop():
                log("Stop flag detected, shutting down monitor")
                clear_followup()
                return 0

            activity = read_activity()
            current_count = len(activity["commands"]) + len(activity["errors"])

            # Only check when there's new activity
            if current_count > last_activity_count or last_activity_count == 0:
                last_activity_count = current_count

                violation = check_skill_compliance(
                    activity, args.provider, args.model, args.api_key, args.base_url
                )

                if violation:
                    skill, reason, severity = violation
                    violation_count += 1
                    log(f"VIOLATION #{violation_count}: {skill} - {reason} ({severity})")
                    set_followup(skill, reason)
                    record_violation(skill, reason, severity)

                    # Print prominent notification
                    print()
                    print("=" * 60)
                    print("DEVSK MONITOR - SKILL VIOLATION DETECTED")
                    print("=" * 60)
                    print(f"Skill: {skill}")
                    print(f"Reason: {reason}")
                    print(f"Severity: {severity}")
                    print(f"Action: Run 'devsk skill {skill}' to review the skill")
                    print("=" * 60)
                    print()

                    if severity == "critical":
                        log("CRITICAL violation - creating stop flag")
                        STOP_FILE.write_text(f"Critical violation: {reason}\n", encoding="utf-8")
                        print()
                        print("!!! AGENT STOPPED - Critical skill violation !!!")
                        print("Resolve the violation and remove ~/.local/share/devsk/monitor/stop.flag to continue")
                        print()
                        return 1
            else:
                # No new activity, clear follow-up if no recent violations
                clear_followup()

            time.sleep(POLL_INTERVAL)

    except KeyboardInterrupt:
        log("Monitor interrupted by user")
        clear_followup()
        return 0


if __name__ == "__main__":
    sys.exit(main())
