#!/usr/bin/env python3
"""devsk interactive configuration.

Interactive TUI for configuring devsk providers, models, and secrets.
Secrets are hidden/replaced by asterisks. Models are fetched live from APIs.

Usage:
  python3 interactive_config.py
  devsk --config
  devsk -c
"""

import json
import os
import sys
import urllib.request
from pathlib import Path

DATA_HOME = Path(os.environ.get("XDG_DATA_HOME", ""))
if not DATA_HOME.is_absolute():
    DATA_HOME = Path.home() / ".local/share"
DEVSK_HOME = DATA_HOME / "devsk"
PROVIDER_DIR = DEVSK_HOME / "providers"
PROVIDERS_FILE = PROVIDER_DIR / "providers.json"
CONFIG_FILE = PROVIDER_DIR / "config.json"

# ANSI colors
BOLD = "\033[1m"
CYAN = "\033[36m"
GREEN = "\033[32m"
YELLOW = "\033[33m"
RED = "\033[31m"
BLUE = "\033[34m"
MAGENTA = "\033[35m"
RESET = "\033[0m"
CLEAR = "\033[2J"
HOME_CURSOR = "\033[H"


def mask_secret(secret):
    """Mask a secret, showing only first 2 and last 2 chars, rest as asterisks."""
    if not secret:
        return "(not set)"
    if len(secret) <= 4:
        return "*" * len(secret)
    return secret[:2] + "*" * (len(secret) - 4) + secret[-2:]


def load_providers():
    if PROVIDERS_FILE.exists():
        try:
            return json.loads(PROVIDERS_FILE.read_text(encoding="utf-8"))
        except (json.JSONDecodeError, OSError):
            pass
    return {"providers": {}, "recommended_models": {}}


def load_config():
    if CONFIG_FILE.exists():
        try:
            return json.loads(CONFIG_FILE.read_text(encoding="utf-8"))
        except (json.JSONDecodeError, OSError):
            pass
    return {}


def save_config(cfg):
    PROVIDER_DIR.mkdir(parents=True, exist_ok=True)
    CONFIG_FILE.write_text(json.dumps(cfg, indent=2) + "\n", encoding="utf-8")


def fetch_models_from_api(provider_info, api_key):
    """Fetch available models from the provider API."""
    base_url = provider_info.get("base_url", "").rstrip("/")
    if not base_url or not api_key:
        return []

    # Try common model listing endpoints
    endpoints = [
        f"{base_url}/models",
        f"{base_url}/v1/models",
    ]

    headers = {
        "Authorization": f"Bearer {api_key}",
        "Content-Type": "application/json",
    }

    for url in endpoints:
        try:
            req = urllib.request.Request(url, headers=headers, method="GET")
            with urllib.request.urlopen(req, timeout=10) as resp:
                data = json.loads(resp.read().decode("utf-8"))
            models = []
            # Handle different API response formats
            if isinstance(data, dict):
                if "data" in data:
                    for item in data["data"]:
                        if isinstance(item, dict):
                            models.append(item.get("id", ""))
                        elif isinstance(item, str):
                            models.append(item)
                elif "models" in data:
                    models = data["models"]
            elif isinstance(data, list):
                for item in data:
                    if isinstance(item, str):
                        models.append(item)
                    elif isinstance(item, dict):
                        models.append(item.get("id", ""))
            return [m for m in models if m][:50]  # Limit to 50
        except Exception:
            continue
    return []


def clear_screen():
    print(CLEAR, end="")


def home_cursor():
    print(HOME_CURSOR, end="")


def print_header(title):
    print(f"{CYAN}{BOLD}{'=' * 60}{RESET}")
    print(f"{CYAN}{BOLD}  {title}{RESET}")
    print(f"{CYAN}{BOLD}{'=' * 60}{RESET}")
    print()


def print_section(title):
    print(f"\n{MAGENTA}{BOLD}▶ {title}{RESET}")
    print(f"{BLUE}{'-' * 40}{RESET}")


def print_notification(msg, type_="info"):
    """Visual notification banner."""
    colors = {
        "info": CYAN,
        "success": GREEN,
        "warning": YELLOW,
        "error": RED,
    }
    color = colors.get(type_, CYAN)
    print(f"\n{color}{BOLD}[{type_.upper()}]{RESET} {msg}\n")


def print_success(msg):
    print(f"{GREEN}OK{RESET} {msg}")


def print_error(msg):
    print(f"{RED}ERROR{RESET} {msg}")


def get_input(prompt, default="", secret=False):
    if default:
        prompt = f"{prompt} [{default}]: "
    else:
        prompt = f"{prompt}: "
    if secret:
        import getpass
        val = getpass.getpass(prompt)
    else:
        val = input(prompt).strip()
    if not val and default:
        return default
    return val


def select_from_list(options, prompt="Select", allow_custom=False):
    """Show a numbered list and return the selected item."""
    print(f"\n{YELLOW}{BOLD}{prompt}:{RESET}")
    for i, opt in enumerate(options, 1):
        print(f"  {CYAN}{i}{RESET}. {opt}")
    if allow_custom:
        print(f"  {CYAN}{len(options) + 1}{RESET}. Custom (enter manually)")
    print(f"  {CYAN}0{RESET}. Back")
    while True:
        try:
            choice = input(f"\n{BOLD}Enter choice:{RESET} ").strip()
            if choice == "0":
                return None
            idx = int(choice) - 1
            if allow_custom and idx == len(options):
                custom = input(f"{BOLD}Enter custom model name:{RESET} ").strip()
                if custom:
                    return custom
                print_error("Model name cannot be empty.")
                continue
            if 0 <= idx < len(options):
                return options[idx]
            print_error("Invalid choice, try again.")
        except (ValueError, EOFError):
            return None


def show_config(cfg, providers_data):
    """Display current config with secrets masked."""
    clear_screen()
    home_cursor()
    print_header("DEVSK CONFIGURATION")
    print(f"{BOLD}Current provider config:{RESET}\n")

    provider = cfg.get("provider", "not set")
    base_url = cfg.get("base_url", "not set")
    model = cfg.get("model", "not set")
    api_key = cfg.get("api_key", "")
    auth_env = cfg.get("auth_env", "DEVSK_API_KEY")

    print(f"  {BOLD}Provider:{RESET}    {provider}")
    print(f"  {BOLD}Base URL:{RESET}     {base_url}")
    print(f"  {BOLD}Model:{RESET}        {model}")
    print(f"  {BOLD}API Key:{RESET}      {mask_secret(api_key)}")
    print(f"  {BOLD}Auth Env Var:{RESET} {auth_env}")
    print(f"  {BOLD}Skills source:{RESET} {cfg.get('skill_source') or 'https://github.com/bitzzdev/devSkills.git'}")
    print(f"  {BOLD}Share transcript excerpts:{RESET} {'yes' if cfg.get('share_transcript') else 'no'}")
    print(f"  {BOLD}Watcher startup:{RESET} {'after first prompt' if cfg.get('watcher_start') == 'first_prompt' else 'immediately'}")
    print(f"  {BOLD}Top-left controls:{RESET} {'shown' if cfg.get('show_top_left_menu') is not False else 'hidden'}")
    print()

    # Show env var status
    print_section("Environment Variables")
    env_vars = ["OPENROUTER_API_KEY", "FREE_GATEWAY_KEY", "NVIDIA_API_KEY", "DEVSK_API_KEY"]
    for ev in env_vars:
        val = os.environ.get(ev, "")
        status = f"{GREEN}SET{RESET}" if val else f"{RED}NOT SET{RESET}"
        print(f"  {ev}: {status} ({mask_secret(val) if val else ''})")
    print()

    # Show available providers
    print_section("Available Providers")
    providers = providers_data.get("providers", {})
    for key, info in providers.items():
        selected = " ← ACTIVE" if key == provider else ""
        env_val = os.environ.get(info.get("auth_env", ""), "")
        key_status = f"{GREEN}key set{RESET}" if env_val else f"{RED}key missing{RESET}"
        print(f"  {CYAN}{key}{RESET} - {info['name']}{selected}")
        print(f"{'':4}   {info.get('description', '')}")
        print(f"{'':4}   Models: {info.get('default_model', 'N/A')} | {key_status}")
    print()


def fetch_and_show_models(provider_key, providers_data, api_key):
    """Fetch models from API and let user select one."""
    providers = providers_data.get("providers", {})
    if provider_key not in providers:
        print_error(f"Unknown provider: {provider_key}")
        return None

    provider_info = providers[provider_key]
    print_notification(f"Fetching models from {provider_key} API...", "info")

    models = fetch_models_from_api(provider_info, api_key)

    # Add default model if not in list
    default_model = provider_info.get("default_model", "")
    if default_model and default_model not in models:
        models.insert(0, default_model)

    if not models:
        print_warning = print_error
        print_warning("Could not fetch models from API. Using defaults.")
        models = [provider_info.get("default_model", "auto")]

    print_section(f"Available Models for {provider_key}")
    print(f"  {YELLOW}(Fetched live from API){RESET}")
    print()

    selected = select_from_list(models, "Select model", allow_custom=True)
    return selected


def edit_provider(providers_data):
    """Interactive provider selection and configuration."""
    clear_screen()
    home_cursor()
    print_header("SELECT PROVIDER")

    providers = providers_data.get("providers", {})
    keys = list(providers.keys())

    print(f"\n{YELLOW}{BOLD}Choose a provider:{RESET}")
    for i, key in enumerate(keys, 1):
        info = providers[key]
        env_val = os.environ.get(info.get("auth_env", ""), "")
        key_status = f"{GREEN}OK key set{RESET}" if env_val else f"{RED}ERROR no key{RESET}"
        print(f"  {CYAN}{i}{RESET}. {key:15} - {info['name']} [{key_status}]")
    print(f"  {CYAN}0{RESET}. Back")

    choice = None
    while True:
        try:
            c = input(f"\n{BOLD}Enter choice:{RESET} ").strip()
            if c == "0":
                return None
            idx = int(c) - 1
            if 0 <= idx < len(keys):
                choice = keys[idx]
                break
            print_error("Invalid choice.")
        except (ValueError, EOFError):
            return None

    if not choice:
        return None

    provider_info = providers[choice]
    clear_screen()
    home_cursor()
    print_header(f"CONFIGURE {choice.upper()}")

    # Base URL
    print(f"\n{BOLD}Base URL:{RESET}")
    current_url = provider_info.get("base_url", "")
    new_url = get_input("Base URL", current_url)
    if new_url.lower() in ("b", "back"):
        return None

    # Model selection - fetch from API
    print(f"\n{BOLD}Model:{RESET}")
    env_var = provider_info.get("auth_env", "DEVSK_API_KEY")
    api_key = os.environ.get(env_var, "")

    if not api_key:
        print_error(f"No API key found in env var {env_var}")
        api_key = get_input(f"Enter {env_var} (or press Enter to skip)", secret=True)

    models = fetch_models_from_api(provider_info, api_key)
    default_model = provider_info.get("default_model", "")
    if default_model and default_model not in models:
        models.insert(0, default_model)
    if not models:
        models = [default_model or "auto"]

    print(f"  Fetching models from {choice} API...")
    for i, m in enumerate(models[:15], 1):
        print(f"  {CYAN}{i}{RESET}. {m}")
    if len(models) > 15:
        print(f"  ... and {len(models) - 15} more")

    model_choice = select_from_list(models, "Select model", allow_custom=True)
    if model_choice is None:
        return None

    # API Key
    print(f"\n{BOLD}API Key:{RESET}")
    current_key_masked = mask_secret(os.environ.get(env_var, ""))
    print(f"  Current: {current_key_masked}")
    new_key = get_input("Enter API key (leave blank to keep current)", secret=True)
    if new_key.lower() in ("b", "back"):
        return None

    # Build config
    cfg = {
        "provider": choice,
        "base_url": new_url,
        "model": model_choice,
        "auth_env": env_var,
    }
    if new_key:
        cfg["api_key"] = new_key
    elif os.environ.get(env_var):
        cfg["api_key"] = os.environ[env_var]
    else:
        cfg["api_key"] = ""

    print(f"  Provider: {choice}")
    print(f"  Base URL: {new_url}")
    print(f"  Model: {model_choice}")
    print(f"  API Key: {mask_secret(cfg['api_key'])}")
    return cfg


def main():
    providers_data = load_providers()
    cfg = load_config()

    while True:
        show_config(cfg, providers_data)

        print(f"{YELLOW}{BOLD}Actions:{RESET}")
        print(f"  {CYAN}1{RESET}. Configure provider")
        print(f"  {CYAN}2{RESET}. Select model (fetch from API)")
        print(f"  {CYAN}3{RESET}. Save & exit")
        print(f"  {CYAN}4{RESET}. Exit without saving")
        print(f"  {CYAN}5{RESET}. Set skills source")
        print(f"  {CYAN}6{RESET}. Configure transcript sharing")
        print(f"  {CYAN}7{RESET}. Set watcher startup")
        print(f"  {CYAN}8{RESET}. Toggle top-left controls")
        print()

        try:
            choice = input(f"{BOLD}Enter choice:{RESET} ").strip()
        except EOFError:
            choice = "4"

        if choice == "1":
            new_cfg = edit_provider(providers_data)
            if new_cfg:
                cfg.update(new_cfg)
                save_config(cfg)
                print_notification("Configuration updated successfully!", "success")
                input(f"\n{BOLD}Press Enter to continue...{RESET}")
        elif choice == "2":
            provider = cfg.get("provider", "")
            if not provider:
                print_error("No provider selected. Configure provider first.")
                input(f"\n{BOLD}Press Enter to continue...{RESET}")
                continue
            api_key = cfg.get("api_key", "") or os.environ.get(
                providers_data.get("providers", {}).get(provider, {}).get("auth_env", "DEVSK_API_KEY"), ""
            )
            new_model = fetch_and_show_models(provider, providers_data, api_key)
            if new_model:
                cfg["model"] = new_model
                save_config(cfg)
                print_success(f"Model set to: {new_model}")
                input(f"\n{BOLD}Press Enter to continue...{RESET}")
        elif choice == "3":
            save_config(cfg)
            print_notification("Configuration saved!", "success")
            print(f"\nConfig file: {CONFIG_FILE}")
            print(f"Provider: {cfg.get('provider', 'not set')}")
            print(f"Model: {cfg.get('model', 'not set')}")
            print(f"API Key: {mask_secret(cfg.get('api_key', ''))}")
            break
        elif choice == "5":
            source = input("Skills Git URL or local path (blank for the default repository): ").strip()
            if not source:
                cfg.pop("skill_source", None)
            elif source.startswith(("https://", "ssh://", "file://", "git@")):
                cfg["skill_source"] = source
            else:
                directory = Path(source).expanduser()
                if directory.is_dir():
                    cfg["skill_source"] = str(directory.resolve())
                else:
                    print_error("Skills folder does not exist.")
                    input("Press Enter to continue...")
        elif choice == "6":
            answer = input("Send best-effort redacted conversation excerpts to the configured model? [y/N] ")
            cfg["share_transcript"] = answer.strip().lower() in {"y", "yes"}
        elif choice == "7":
            startup = input("Start the watcher [1] immediately or [2] after the first prompt? ").strip()
            if startup in {"1", "2"}:
                cfg["watcher_start"] = "immediate" if startup == "1" else "first_prompt"
            else:
                print_error("Choose 1 or 2.")
                input("Press Enter to continue...")
        elif choice == "8":
            cfg["show_top_left_menu"] = cfg.get("show_top_left_menu") is False
        elif choice == "4":
            print_notification("Exiting without saving changes.", "warning")
            break
        else:
            print_error("Invalid choice.")


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print(f"\n{YELLOW}Interrupted by user.{RESET}")
        sys.exit(0)
