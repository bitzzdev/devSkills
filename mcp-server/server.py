#!/usr/bin/env python3
"""devsk MCP Server - Smart background subagent watcher.

Runs as an MCP stdio server, watching the main agent's work for difficulties
(build failures, stack issues, CI problems) and sending skill follow-up
notifications suggesting which skill to use.

Configurable: same model as main agent or custom provider/model/api-base.
Can be turned on/off.
"""

import asyncio
import json
import os
import sys
from datetime import datetime, timezone
from pathlib import Path

# MCP protocol implementation over stdio
DATA_HOME = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
DEVSK_HOME = DATA_HOME / "devsk"
MCP_DIR = DEVSK_HOME / "mcp"
CONFIG_FILE = MCP_DIR / "config.json"
SKILL_FOLLOWUP_FILE = MCP_DIR / "skill-followup.json"
WATCHER_LOG = MCP_DIR / "watcher.log"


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
    with WATCHER_LOG.open("a", encoding="utf-8") as f:
        f.write(f"{datetime.now(timezone.utc).isoformat()} {msg}\n")


# MCP protocol handlers
async def handle_list_tools():
    return {
        "tools": [
            {
                "name": "devsk_status",
                "description": "Show devsk MCP watcher status and configuration",
                "inputSchema": {"type": "object", "properties": {}},
            },
            {
                "name": "devsk_skill_followup",
                "description": "Get the current skill follow-up recommendation",
                "inputSchema": {"type": "object", "properties": {}},
            },
            {
                "name": "devsk_set_config",
                "description": "Set MCP watcher config (enabled, mode, provider, model, api_base)",
                "inputSchema": {
                    "type": "object",
                    "properties": {
                        "enabled": {"type": "boolean"},
                        "mode": {"type": "string", "enum": ["always-on", "on-demand"]},
                        "provider": {"type": "string"},
                        "model": {"type": "string"},
                        "api_base": {"type": "string"},
                    },
                },
            },
            {
                "name": "devsk_get_config",
                "description": "Get current MCP watcher config",
                "inputSchema": {"type": "object", "properties": {}},
            },
            {
                "name": "devsk_detect_difficulty",
                "description": "Detect if the main agent is having difficulties and suggest a skill",
                "inputSchema": {
                    "type": "object",
                    "properties": {
                        "error": {"type": "string", "description": "Error message or build failure"},
                        "context": {"type": "string", "description": "Context about what the agent was doing"},
                    },
                },
            },
        ]
    }


async def handle_call_tool(name, args):
    cfg = load_config()

    if name == "devsk_status":
        fup = load_followup()
        return {
            "content": [
                {
                    "type": "text",
                    "text": json.dumps(
                        {
                            "enabled": cfg.get("enabled", False),
                            "mode": cfg.get("mode", "off"),
                            "variant": cfg.get("variant", "off"),
                            "provider": cfg.get("provider", "same-as-main"),
                            "model": cfg.get("model", "same-as-main"),
                            "api_base": cfg.get("api_base", "default"),
                            "skill_followup": fup,
                        },
                        indent=2,
                    ),
                }
            ]
        }

    elif name == "devsk_skill_followup":
        fup = load_followup()
        if fup:
            return {
                "content": [
                    {
                        "type": "text",
                        "text": f"{fup.get('skill')}: {fup.get('reason')}",
                    }
                ]
            }
        return {"content": [{"type": "text", "text": "No active skill follow-up."}]}

    elif name == "devsk_set_config":
        if "enabled" in args:
            cfg["enabled"] = args["enabled"]
        if "mode" in args:
            cfg["mode"] = args["mode"]
        if "provider" in args:
            cfg["provider"] = args["provider"]
        if "model" in args:
            cfg["model"] = args["model"]
        if "api_base" in args:
            cfg["api_base"] = args["api_base"]
        save_config(cfg)
        return {"content": [{"type": "text", "text": f"Config updated: {json.dumps(cfg, indent=2)}"}]}

    elif name == "devsk_get_config":
        return {"content": [{"type": "text", "text": json.dumps(cfg, indent=2)}]}

    elif name == "devsk_detect_difficulty":
        error = args.get("error", "")
        context = args.get("context", "")

        # Simple difficulty detection: map error patterns to skills
        skill = "errorDocs"
        reason = "Build or command failure detected"
        if "CI" in error or "github actions" in error.lower():
            skill = "ci-watch"
            reason = "CI failure detected; check workflow logs"
        elif "test" in error.lower():
            skill = "testing-strategy"
            reason = "Test failure detected; add regression coverage"
        elif "syntax" in error.lower() or "compile" in error.lower():
            skill = "errorDocs"
            reason = "Syntax/compile error; search exact error and open versioned docs"
        elif "stack" in error.lower() or "traceback" in error.lower():
            skill = "debug-and-fix"
            reason = "Stack trace detected; diagnose root cause"

        if cfg.get("enabled", False):
            set_followup(skill, reason)
            log_watcher(f"Difficulty detected: {error[:100]} -> {skill}")

        return {
            "content": [
                {
                    "type": "text",
                    "text": json.dumps(
                        {
                            "detected": bool(error),
                            "skill": skill,
                            "reason": reason,
                            "followup_set": cfg.get("enabled", False),
                        },
                        indent=2,
                    ),
                }
            ]
        }

    return {"content": [{"type": "text", "text": f"Unknown tool: {name}"}]}


async def main():
    # MCP stdio protocol: read JSON-RPC messages from stdin, write responses to stdout
    # Each message is Content-Length header + JSON body (like LSP)
    while True:
        # Read headers
        headers = {}
        while True:
            line = sys.stdin.readline()
            if not line:
                return
            line = line.strip()
            if not line:
                break
            if ":" in line:
                key, value = line.split(":", 1)
                headers[key.strip()] = value.strip()

        content_length = int(headers.get("Content-Length", 0))
        if content_length == 0:
            continue

        body = sys.stdin.read(content_length)
        if not body:
            return

        try:
            message = json.loads(body)
        except json.JSONDecodeError:
            continue

        method = message.get("method", "")
        params = message.get("params", {})
        msg_id = message.get("id")

        if method == "initialize":
            result = {
                "protocolVersion": "2024-11-05",
                "capabilities": {"tools": {}},
                "serverInfo": {"name": "devsk-mcp", "version": "1.0.0"},
            }
        elif method == "tools/list":
            result = await handle_list_tools()
        elif method == "tools/call":
            tool_name = params.get("name", "")
            tool_args = params.get("arguments", {})
            result = await handle_call_tool(tool_name, tool_args)
        else:
            result = {"error": f"Unknown method: {method}"}

        response = {"jsonrpc": "2.0"}
        if msg_id is not None:
            response["id"] = msg_id
        response["result"] = result

        resp_body = json.dumps(response).encode("utf-8")
        sys.stdout.write(f"Content-Length: {len(resp_body)}\r\n\r\n")
        sys.stdout.write(resp_body.decode("utf-8"))
        sys.stdout.flush()


if __name__ == "__main__":
    asyncio.run(main())
