#!/usr/bin/env python3
"""Install shared agent rules from rules/ JSON into workspaces.

Copies each rules/<name>.json into the target workspace. Maintains a
workspace registry in XDG config.
"""

import argparse
import json
import os
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

BEGIN = "<!-- BEGIN SHARED SKILLS INSTRUCTIONS -->"
END = "<!-- END SHARED SKILLS INSTRUCTIONS -->"
FILES = (
    "AGENTS.json", "CLAUDE.json", "CODEX.json", "COPILOT.json", "CURSOR.json",
    "GEMINI.json", "KIRO.json", "OPENCODE.json",
)

def merge_content(existing, incoming, relative):
    """Merge incoming template content into existing content using markers."""
    prefix, section, suffix = template_parts(incoming, relative)
    if existing is None:
        return incoming.rstrip() + "\n", "created"
    starts, ends = existing.count(BEGIN), existing.count(END)
    if starts != ends or starts > 1:
        raise ValueError(f"{relative}: existing managed markers are incomplete or duplicated")
    if starts == 1:
        start = existing.index(BEGIN)
        finish = existing.index(END) + len(END)
        if finish <= start:
            raise ValueError(f"{relative}: existing end marker appears before begin marker")
        updated = existing[:start] + section + existing[finish:]
        return updated.rstrip() + "\n", "updated"
    updated = apply_frontmatter(existing, prefix, relative)
    separator = "" if not updated or updated.endswith("\n\n") else "\n" if updated.endswith("\n") else "\n\n"
    return updated + separator + section + suffix, "appended"


def template_parts(content, relative):
    if content.count(BEGIN) != 1 or content.count(END) != 1:
        raise ValueError(f"{relative}: template must contain exactly one marker pair")
    start = content.index(BEGIN)
    finish = content.index(END) + len(END)
    if finish <= start:
        raise ValueError(f"{relative}: end marker appears before begin marker")
    return content[:start], content[start:finish], content[finish:]


def apply_frontmatter(existing, prefix, relative):
    if not prefix.startswith("---\n"):
        return existing
    required = prefix.splitlines()[1:-1]
    if existing.startswith("---\n"):
        closing = existing.find("\n---\n", 4)
        if closing < 0:
            raise ValueError(f"{relative}: existing YAML frontmatter is not closed")
        lines, body = existing[4:closing].splitlines(), existing[closing + 5:]
    else:
        lines, body = [], existing
    for item in required:
        if ":" not in item:
            continue
        key = item.split(":", 1)[0].strip()
        matches = [i for i, line in enumerate(lines) if line.split(":", 1)[0].strip() == key]
        if matches:
            if key in {"alwaysApply", "inclusion"}:
                lines[matches[0]] = item
        else:
            lines.append(item)
    return "---\n" + "\n".join(lines) + "\n---\n" + body




def default_registry() -> Path:
    configured = os.environ.get("XDG_CONFIG_HOME", "").strip()
    candidate = Path(configured).expanduser() if configured else Path.home() / ".config"
    if not candidate.is_absolute():
        candidate = Path.home() / ".config"
    return candidate / "agent-skills" / "workspaces.json"


def load_registry(registry: Path) -> list[str]:
    if registry.is_symlink():
        raise ValueError(f"refusing to read symlinked workspace registry: {registry}")
    if not registry.exists():
        return []
    try:
        data = json.loads(registry.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        raise ValueError(f"cannot read workspace registry {registry}: {error}") from error
    if not isinstance(data, dict) or data.get("version") != 1 or not isinstance(data.get("workspaces"), list):
        raise ValueError(f"invalid workspace registry format: {registry}")
    paths = data["workspaces"]
    if any(not isinstance(item, str) or not Path(item).is_absolute() for item in paths):
        raise ValueError(f"workspace registry contains an invalid path: {registry}")
    return list(dict.fromkeys(paths))


def save_registry(registry: Path, workspaces: list[str]) -> None:
    if registry.is_symlink():
        raise ValueError(f"refusing to overwrite symlinked workspace registry: {registry}")
    registry.parent.mkdir(parents=True, exist_ok=True)
    payload = json.dumps({"version": 1, "workspaces": sorted(set(workspaces))}, indent=2) + "\n"
    fd, temporary = tempfile.mkstemp(prefix=".workspaces.", suffix=".tmp", dir=registry.parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as stream:
            stream.write(payload)
            stream.flush()
            os.fsync(stream)
        os.chmod(temporary, 0o600)
        os.replace(temporary, registry)
    except Exception:
        try:
            os.unlink(temporary)
        except FileNotFoundError:
            pass
        raise


def install(source: Path, target: Path, dry_run: bool = False) -> list[tuple[str, str]]:
    """Copy all rules/<name>.json from source into target workspace."""
    target = target.expanduser()
    if target.is_symlink():
        raise ValueError(f"refusing to install into symlinked workspace: {target}")
    if target.exists() and not target.is_dir():
        raise ValueError(f"workspace target is not a directory: {target}")
    target = target.resolve()

    results = []
    rules_dir = source / "rules"
    if not rules_dir.is_dir():
        print(f"no rules/ directory in {source}; skipping rule installation")
        return results

    rules_target = target / "rules"
    for rule_json in sorted(rules_dir.glob("*.json")):
        destination = rules_target / rule_json.name
        if destination.is_symlink():
            raise ValueError(f"refusing to modify symlink: {destination}")
        if dry_run:
            results.append((str(destination), "would-copy"))
        else:
            destination.parent.mkdir(parents=True, exist_ok=True)
            destination.write_text(rule_json.read_text(encoding="utf-8"), encoding="utf-8")
            results.append((str(destination), "copied"))

    return results


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, required=True, help="skills repository root containing rules/")
    parser.add_argument("--registry", type=Path, default=default_registry())
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--target", type=Path, help="install rules into a workspace, then refresh all registered workspaces")
    group.add_argument("--refresh-registered", action="store_true")
    group.add_argument("--forget", type=Path, help="unregister a workspace without deleting its files")
    group.add_argument("--list", action="store_true")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    source, registry = args.source.resolve(), args.registry.expanduser().absolute()
    try:
        workspaces = load_registry(registry)
        if args.list:
            for workspace in workspaces:
                print(workspace)
            print(f"registered workspaces: {len(workspaces)}")
            return 0
        if args.forget is not None:
            target = Path(args.forget).expanduser().absolute()
            updated = [item for item in workspaces if item != str(target)]
            if len(updated) == len(workspaces):
                print(f"workspace was not registered: {target}")
            elif args.dry_run:
                print(f"would-unregister: {target}")
            else:
                save_registry(registry, updated)
                print(f"unregistered: {target}")
            return 0

        new_target = None
        if args.target is not None:
            target = Path(args.target).expanduser().absolute()
            target_str = str(target)
            if target_str not in workspaces:
                new_target = target
                workspaces.append(target_str)
                print(f"{'would-register' if args.dry_run else 'register-after-install'}: {target}")
            else:
                print(f"already registered: {target}")

        if not workspaces:
            print(f"registered workspaces: 0 ({registry})")
            return 0

        total = 0
        for workspace in workspaces:
            path = Path(workspace)
            is_new = workspace == str(new_target) if new_target else False
            if not path.exists() and is_new and not args.dry_run:
                path.mkdir(parents=True, exist_ok=True)
            if not path.is_dir() and not (args.dry_run and is_new):
                print(f"skipped missing workspace (kept registered): {workspace}", file=sys.stderr)
                continue
            print(f"refreshing workspace: {workspace}")
            total += len(install(source, path, args.dry_run))

        if new_target is not None and not args.dry_run:
            save_registry(registry, workspaces)
            print(f"registered: {new_target}")
        print(f"instruction files processed: {total}")
        print(f"registered workspaces: {len(workspaces)} ({registry})")
    except (OSError, ValueError) as error:
        print(f"agent instruction installation failed: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
