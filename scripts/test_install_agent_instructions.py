from __future__ import annotations

import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from install_agent_instructions import default_registry, install, load_registry


class AgentInstructionInstallerTests(unittest.TestCase):
    def make_templates(self, source: Path) -> None:
        """Create a rules/ directory with JSON rule files."""
        rules_dir = source / "rules"
        rules_dir.mkdir(parents=True, exist_ok=True)
        for name in ("CLAUDE.json", "CODEX.json", "OPENCODE.json"):
            (rules_dir / f"{name}").write_text(
                json.dumps({"name": name, "content": f"managed {name}"}, indent=2) + "\n",
                encoding="utf-8",
            )

    def run_cli(self, source: Path, registry: Path, *args: str) -> subprocess.CompletedProcess[str]:
        script = Path(__file__).with_name("install_agent_instructions.py")
        return subprocess.run(
            [sys.executable, str(script), "--source", str(source), "--registry", str(registry), *args],
            check=False, capture_output=True, text=True,
        )

    def test_creates_root_and_native_agent_files(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, target = root / "templates", root / "workspace"
            self.make_templates(source)
            self.assertEqual(len(install(source, target)), 3)
            for name in ("CLAUDE.json", "CODEX.json", "OPENCODE.json"):
                dest = target / "rules" / name
                self.assertTrue(dest.exists(), f"{dest} missing")
                data = json.loads(dest.read_text(encoding="utf-8"))
                self.assertEqual(data["content"], f"managed {name}")

    def test_dry_run_does_not_write(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, target = root / "templates", root / "workspace"
            self.make_templates(source)
            self.assertEqual(len(install(source, target, True)), 3)
            self.assertFalse(target.exists())

    def test_cli_registers_workspace_and_default_refresh_updates_it(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, target, registry = root / "templates", root / "workspace", root / "config/workspaces.json"
            self.make_templates(source)
            result = self.run_cli(source, registry, "--target", str(target))
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn(str(target.resolve()), load_registry(registry))
            agents = target / "rules" / "CLAUDE.json"
            agents.write_text('{"name":"CLAUDE.json","content":"outdated"}', encoding="utf-8")
            refresh = self.run_cli(source, registry, "--refresh-registered")
            self.assertEqual(refresh.returncode, 0, refresh.stderr)
            data = json.loads(agents.read_text(encoding="utf-8"))
            self.assertEqual(data["content"], "managed CLAUDE.json")
            self.assertNotEqual(data["content"], "outdated")

    def test_cli_deduplicates_lists_and_unregisters_workspaces(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, target, registry = root / "templates", root / "workspace", root / "config/workspaces.json"
            self.make_templates(source)
            for _ in range(2):
                result = self.run_cli(source, registry, "--target", str(target))
                self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(len(load_registry(registry)), 1)
            listing = self.run_cli(source, registry, "--list")
            self.assertEqual(listing.returncode, 0, listing.stderr)
            self.assertIn(str(target.resolve()), listing.stdout)
            forget = self.run_cli(source, registry, "--forget", str(target))
            self.assertEqual(forget.returncode, 0, result.stderr)
            self.assertEqual(load_registry(registry), [])

    def test_cli_dry_run_does_not_register_or_create_workspace(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, target, registry = root / "templates", root / "workspace", root / "config/workspaces.json"
            self.make_templates(source)
            result = self.run_cli(source, registry, "--target", str(target), "--dry-run")
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertFalse(target.exists())
            self.assertFalse(registry.exists())
            self.assertIn("would-register:", result.stdout)

    def test_registry_respects_xdg_config_home_and_falls_back_when_invalid(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            custom = home / "custom-config"
            with patch("install_agent_instructions.Path.home", return_value=home):
                with patch.dict(os.environ, {"XDG_CONFIG_HOME": str(custom)}):
                    self.assertEqual(default_registry(), custom / "agent-skills" / "workspaces.json")
                with patch.dict(os.environ, {"XDG_CONFIG_HOME": ""}):
                    self.assertEqual(default_registry(), home / ".config" / "agent-skills" / "workspaces.json")
                with patch.dict(os.environ, {"XDG_CONFIG_HOME": "relative-config"}):
                    self.assertEqual(default_registry(), home / ".config" / "agent-skills" / "workspaces.json")

    def test_registry_rejects_invalid_data_and_symlinks(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            registry = root / "workspaces.json"
            registry.write_text(json.dumps({"version": 2, "workspaces": []}), encoding="utf-8")
            with self.assertRaises(ValueError):
                load_registry(registry)
            actual = root / "actual.json"
            actual.write_text('{"version":1,"workspaces":[]}', encoding="utf-8")
            link = root / "link.json"
            link.symlink_to(actual)
            with self.assertRaises(ValueError):
                load_registry(link)

    def test_real_rules_are_valid_json(self):
        source = Path(__file__).resolve().parents[1] / "rules"
        self.assertTrue(source.is_dir(), "rules/ directory must exist")
        for rule_file in sorted(source.glob("*.json")):
            data = json.loads(rule_file.read_text(encoding="utf-8"))
            self.assertIn("name", data, rule_file.name)
            self.assertIn("content", data, rule_file.name)


if __name__ == "__main__":
    unittest.main()
