#!/usr/bin/env python3
"""devsk mcp - smart, configurable MCP server watcher.

Installs and manages a background MCP subagent that watches the main agent's
work for difficulties (build failures, stack issues, CI problems) and sends
skill follow-up notifications suggesting which skill to use.

Usage:
  devsk mcp same-model always-on <harness>
  devsk mcp custom always-on <harness> --provider <p> --model <m> [--api-base <url>]
  devsk mcp same-model on-demand all
  devsk mcp status
  devsk mcp skill-followup

Harnesses: codex, claude, opencode, aider, kilo, pi, all
"""

import argparse
import json
import os
import sys
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA_HOME = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
DEVSK_HOME = DATA_HOME / "devsk"
MCP_DIR = DEVSK_HOME / "mcp"
CONFIG_FILE = MCP_DIR / "config.json"
SKILL_FOLLOWUP_FILE = MCP_DIR / "skill-followup.json"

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


def cmd_status():
    cfg = load_config()
    print("=== devsk MCP watcher status ===")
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


def cmd_install(variant, mode, harness, provider, model, api_base):
    cfg = load_config()
    enabled_harnesses = set(cfg.get("harnesses", []))
    targets = list(HARNESSES.keys()) if harness == "all" else [harness]
    for h in targets:
        path = HARNESSES.get(h)
        if not path:
            print(f"unsupported harness: {h}", file=sys.stderr)
            continue
        path.parent.mkdir(parents=True, exist_ok=True)
        entry = {
            "enabled": True,
            "mode": mode,
            "variant": variant,
            "provider": provider,
            "model": model,
            "api_base": api_base,
            "skill_followup": True,
        }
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
        enabled_harnesses.add(h)
        print(f"Installed MCP watcher for {h} at {path} (variant={variant}, mode={mode})")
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


def main():
    if len(sys.argv) < 2:
        print("Usage: mcp_watcher.py <same-model|custom> <always-on|on-demand> <harness> [--provider X --model Y --api-base Z]")
        print("       mcp_watcher.py status")
        print("       mcp_watcher.py skill-followup")
        return 2

    command = sys.argv[1]

    if command == "status":
        return cmd_status()
    if command == "skill-followup":
        return cmd_skill_followup()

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
