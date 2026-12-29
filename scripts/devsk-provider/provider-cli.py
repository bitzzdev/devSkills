#!/usr/bin/env python3
"""devsk provider management CLI.

Usage:
  python3 provider-cli.py list          # List all providers and models
  python3 provider-cli.py select <name> # Select a provider
  python3 provider-cli.py models <name> # List models for a provider
  python3 provider-cli.py config        # Show current provider config
"""

import json
import os
import sys
from pathlib import Path

DATA_HOME = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
DEVSK_HOME = DATA_HOME / "devsk"
PROVIDER_DIR = DEVSK_HOME / "providers"
PROVIDERS_FILE = Path(__file__).with_name("providers.json")
CONFIG_FILE = PROVIDER_DIR / "config.json"


def load_providers():
    if PROVIDERS_FILE.exists():
        return json.loads(PROVIDERS_FILE.read_text(encoding="utf-8"))
    return {"providers": {}, "recommended_models": {}}


def load_config():
    if CONFIG_FILE.exists():
        try:
            return json.loads(CONFIG_FILE.read_text(encoding="utf-8"))
        except (json.JSONDecodeError, OSError):
            return {}
    return {}


def save_config(cfg):
    PROVIDER_DIR.mkdir(parents=True, exist_ok=True)
    CONFIG_FILE.write_text(json.dumps(cfg, indent=2) + "\n", encoding="utf-8")


def cmd_list():
    data = load_providers()
    providers = data.get("providers", {})
    print("Available providers:")
    print()
    for key, info in providers.items():
        auth_env = info.get("auth_env", "DEVSK_API_KEY")
        api_key = os.environ.get(auth_env, "")
        has_key = "set" if api_key else "unset"
        print(f"  {key:15} {info['name']:25} {info.get('default_model', 'N/A'):30} key:{has_key}")
        print(f"{'':17} {info.get('description', '')}")
    print()


def cmd_select(name):
    data = load_providers()
    providers = data.get("providers", {})
    if name not in providers:
        print(f"Unknown provider: {name}")
        print(f"Available: {', '.join(providers.keys())}")
        sys.exit(1)
    info = providers[name]
    cfg = load_config()
    cfg["provider"] = name
    cfg["base_url"] = info.get("base_url", "")
    cfg["model"] = info.get("default_model", "")
    cfg["auth_env"] = info.get("auth_env", "DEVSK_API_KEY")
    save_config(cfg)
    print(f"Selected provider: {name}")
    print(f"  Base URL: {info.get('base_url', '')}")
    print(f"  Default model: {info.get('default_model', '')}")
    print(f"  Auth env var: {info.get('auth_env', 'DEVSK_API_KEY')}")
    print(f"  Set {info.get('auth_env', 'DEVSK_API_KEY')} in your environment")


def cmd_models(name):
    data = load_providers()
    models = data.get("recommended_models", {}).get(name, [])
    if not models:
        print(f"No recommended models for provider: {name}")
        return
    print(f"Recommended models for {name}:")
    for m in models:
        print(f"  {m}")


def cmd_config():
    cfg = load_config()
    if not cfg:
        print("No provider configured yet.")
        print("Run: devsk provider select <name>")
        return
    print("Current provider config:")
    for k, v in cfg.items():
        if k == "api_key":
            v = "***" if v else "(not set)"
        print(f"  {k}: {v}")


def main():
    if len(sys.argv) < 2:
        print("Usage: devsk provider <list|select|models|config> [name]")
        sys.exit(1)
    cmd = sys.argv[1]
    if cmd == "list":
        cmd_list()
    elif cmd == "select":
        if len(sys.argv) < 3:
            print("Usage: devsk provider select <name>")
            sys.exit(1)
        cmd_select(sys.argv[2])
    elif cmd == "models":
        if len(sys.argv) < 3:
            print("Usage: devsk provider models <name>")
            sys.exit(1)
        cmd_models(sys.argv[2])
    elif cmd == "config":
        # Launch interactive config TUI
        import subprocess
        subprocess.run([sys.executable, str(PROVIDER_DIR / "interactive_config.py")])
    else:
        print(f"Unknown command: {cmd}")
        sys.exit(1)


if __name__ == "__main__":
    main()
