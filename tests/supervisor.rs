use serde_json::{json, Value};
use std::fs;
use std::os::unix::fs::PermissionsExt;
use std::path::Path;
use std::process::{Command, Output};

const BINARY: &str = env!("CARGO_BIN_EXE_devsk");

fn executable(path: &Path, source: &str) {
    fs::write(path, source).unwrap();
    fs::set_permissions(path, fs::Permissions::from_mode(0o700)).unwrap();
}

fn launch(root: &Path, arguments: &[&str]) -> Output {
    Command::new(BINARY)
        .args(arguments)
        .current_dir(root)
        .env("HOME", root)
        .env("XDG_DATA_HOME", root.join("data"))
        .env("CODEX_HOME", root.join(".codex"))
        .env("CLAUDE_CONFIG_DIR", root.join(".claude"))
        .env("DEVSK_TEST_BINARY", BINARY)
        .env_remove("DEVSK_PROVIDER")
        .env_remove("DEVSK_API_KEY")
        .env_remove("OPENROUTER_API_KEY")
        .output()
        .unwrap()
}

fn catalog(root: &Path) {
    fs::create_dir_all(root.join("skills/errorDocs")).unwrap();
    fs::write(root.join("skills/AGENTS.md"), "Example project rules.").unwrap();
    fs::write(
        root.join("skills/errorDocs/SKILL.md"),
        "---\nname: errorDocs\ndescription: Read after a failed tool.\n---\nResearch the failure.",
    )
    .unwrap();
}

#[test]
fn dry_run_and_passthrough_do_not_fetch_skills() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path();
    executable(&root.join("codex"), "#!/bin/sh\nprintf '%s\n' \"$@\"\n");
    let preview = launch(
        root,
        &["--dry-run", "--skills", "missing", "run", "./codex"],
    );
    assert!(preview.status.success());
    assert!(!root.join("data").exists());
    let output = launch(
        root,
        &["--skills", "missing", "run", "./codex", "login", "status"],
    );
    assert_eq!(String::from_utf8_lossy(&output.stdout), "login\nstatus\n");
}

#[test]
fn wraps_agents_without_hooks_preserving_arguments_and_exit_status() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path();
    catalog(root);
    fs::create_dir(root.join(".codex")).unwrap();
    fs::write(
        root.join(".codex/hooks.json"),
        r#"{"hooks":{"PostToolUse":[{"hooks":[{"type":"command","command":"a-user-hook"},{"type":"command","command":"/opt/devsk __devsk_supervisor_hook"}]}],"UserPromptSubmit":[{"command":"devsk mcp watch"}]}}"#,
    ).unwrap();
    let fixture = r#"#!/usr/bin/env python3
import os, pathlib, sys, time
assert sys.argv[1:] == ["exec", "--model", "main agent model", "--", "literal args"]
assert "DEVSK_SESSION_DIR" not in os.environ
assert "Example project rules" in pathlib.Path(os.environ["DEVSK_CONTEXT_PATH"]).read_text()
print("native output", flush=True)
print("error: build failed", file=sys.stderr, flush=True)
status = pathlib.Path(os.environ["DEVSK_CONTEXT_PATH"]).with_name("status")
for _ in range(40):
    if "Suggested skill errorDocs" in status.read_text():
        break
    time.sleep(.1)
sys.exit(19)
"#;
    for agent in ["codex", "claude"] {
        executable(&root.join(agent), fixture);
        let binary = format!("./{agent}");
        let output = launch(
            root,
            &[
                "--skills",
                "skills",
                "run",
                &binary,
                "exec",
                "--model",
                "main agent model",
                "--",
                "literal args",
            ],
        );
        assert_eq!(
            output.status.code(),
            Some(19),
            "{}",
            String::from_utf8_lossy(&output.stderr)
        );
        assert_eq!(
            String::from_utf8_lossy(&output.stdout).trim(),
            "native output"
        );
        assert!(String::from_utf8_lossy(&output.stderr).contains("Suggested skill errorDocs"));
    }
    let installed: Value =
        serde_json::from_slice(&fs::read(root.join(".codex/hooks.json")).unwrap()).unwrap();
    assert_eq!(
        installed,
        json!({"hooks":{"PostToolUse":[{"hooks":[{"type":"command","command":"a-user-hook"}]}]}})
    );
    assert!(!root.join(".claude/settings.json").exists());
    assert_eq!(
        fs::read_dir(root.join("data/devsk/sessions"))
            .unwrap()
            .count(),
        0
    );
}

#[test]
fn watcher_contacts_model_at_launch_and_reviews_agent_output_without_hooks() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path();
    catalog(root);
    executable(
        &root.join("codex"),
        r#"#!/usr/bin/env python3
import sys
print("agent ready", flush=True)
for command in sys.stdin:
    if command.strip() == "fail":
        print("error: build failed", flush=True)
    if command.strip() == "quit":
        sys.exit(19)
"#,
    );
    let output = Command::new("python3")
        .arg("-c")
        .arg(r#"
import fcntl, json, os, pathlib, pty, select, struct, subprocess, termios, threading, time
from http.server import BaseHTTPRequestHandler, HTTPServer
from queue import Queue

root = pathlib.Path.cwd()
settings = root / "data/devsk/providers/config.json"
settings.parent.mkdir(parents=True)
requests = Queue()
gates = Queue()
class ModelHandler(BaseHTTPRequestHandler):
    def do_POST(self):
        request = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        requests.put(request)
        status, reply = gates.get(timeout=6)
        self.send_response(status)
        self.end_headers()
        self.wfile.write(json.dumps({"choices": [{"message": {"content": reply}}]}).encode())

class PtySession:
    def __init__(self, port, columns):
        settings.write_text(json.dumps({"watcher_start": "first_prompt", "provider": "custom",
                                        "base_url": f"http://127.0.0.1:{port}", "model": "fixture-model"}))
        self.master, self.slave = pty.openpty()
        fcntl.ioctl(self.slave, termios.TIOCSWINSZ, struct.pack("HHHH", 24, columns, 0, 0))
        self.original = termios.tcgetattr(self.slave)
        self.proc = subprocess.Popen(
            [os.environ["DEVSK_TEST_BINARY"], "--skills", "skills", "run", "./codex"],
            stdin=self.slave, stdout=self.slave, stderr=self.slave,
            env={**os.environ, "TERM": "xterm-256color"},
        )
        self.received = b""
    def expect(self, *needles):
        deadline = time.monotonic() + 7
        while not all(needle in self.received for needle in needles):
            if time.monotonic() >= deadline:
                raise AssertionError((needles, self.received[-1000:]))
            if select.select([self.master], [], [], .05)[0]:
                self.received += os.read(self.master, 8192)
        end = max(self.received.index(needle) + len(needle) for needle in needles)
        self.received = self.received[end:]
    def send(self, data):
        os.write(self.master, data)
    def close(self):
        try:
            self.send(b"quit\n")
            assert self.proc.wait(timeout=5) == 19
            assert termios.tcgetattr(self.slave) == self.original
        finally:
            if self.proc.poll() is None:
                self.proc.terminate()
                self.proc.wait(timeout=15)
            os.close(self.slave)
            os.close(self.master)

with HTTPServer(("127.0.0.1", 0), ModelHandler) as server:
    worker = threading.Thread(target=server.serve_forever, daemon=True)
    worker.start()
    session = PtySession(server.server_port, 100)
    try:
        session.expect(b"agent ready", b"Checking watcher model")
        startup = requests.get(timeout=5)
        assert startup["model"] == "fixture-model"
        assert startup["messages"] == [{"role": "user", "content": "Reply with exactly OK."}]
        gates.put((200, "OK"))
        session.expect(b"Watcher model replied")
        session.send(b"\x1b[19~")
        session.expect(b"Paused (F7 to resume)")
        session.send(b"\x1b[18~")
        session.expect(b"Watching agent activity")
        session.send(b"fail\n")
        review = requests.get(timeout=5)
        evidence = review["messages"][1]["content"]
        assert "Possible tool failure" in evidence
        assert "error: build failed" not in evidence
        gates.put((200, "errorDocs"))
        session.expect(b"Suggested skill errorDocs")
        assert not (root / ".codex/hooks.json").exists()
    finally:
        session.close()

    session = PtySession(server.server_port, 65)
    try:
        session.expect(b"\x1b[17;1H\x1b[0;1;30;46mDevSK watcher", b"Checking watcher model")
        requests.get(timeout=5)
        gates.put((429, ""))
        session.expect(b"Watcher model check failed: HTTP 429")
    finally:
        session.close()
    server.shutdown()
"#)
        .current_dir(root)
        .env("HOME", root)
        .env("XDG_DATA_HOME", root.join("data"))
        .env("CODEX_HOME", root.join(".codex"))
        .env("DEVSK_TEST_BINARY", BINARY)
        .env_remove("DEVSK_PROVIDER")
        .env_remove("DEVSK_API_KEY")
        .output()
        .unwrap();
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
}
