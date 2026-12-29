use serde_json::{json, Value};
use std::fs;
use std::io::{Read, Write};
use std::net::TcpListener;
use std::os::unix::fs::PermissionsExt;
use std::path::Path;
use std::process::{Command, Output};
use std::thread;
use std::time::Duration;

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
fn wraps_codex_and_claude_preserving_args_exit_and_hooks() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path();
    catalog(root);
    fs::create_dir(root.join(".codex")).unwrap();
    fs::write(root.join(".codex/hooks.json"), r#"{"hooks":{"PostToolUse":[{"hooks":[{"type":"command","command":"another-hook"}]}],"UserPromptSubmit":[{"command":"devsk mcp watch"}]}}"#).unwrap();
    let fixture = r#"#!/usr/bin/env python3
import json, os, pathlib, subprocess, sys, time
assert sys.argv[1:] == ["exec", "--model", "main agent model", "--", "literal args"]
binary = os.environ["DEVSK_TEST_BINARY"]
transcript = pathlib.Path("session.jsonl").absolute()
transcript.write_text(json.dumps({"type":"assistant","message":{"role":"assistant","content":[{"type":"text","text":"The tool failed."}]}}) + "\n")
def event(name, **fields):
    payload = dict(hook_event_name=name, session_id="fixture", transcript_path=str(transcript), **fields)
    output = subprocess.check_output([binary, "__devsk_supervisor_hook"], input=json.dumps(payload).encode())
    return json.loads(output)
start = event("SessionStart")
assert "Example project rules" in start["hookSpecificOutput"]["additionalContext"]
event("UserPromptSubmit", prompt="Repair a build")
event("PostToolUse", tool_name="Bash", tool_response={"exit_code":1})
for _ in range(35):
    decision = event("PostToolUse", tool_name="Read")
    if "errorDocs" in json.dumps(decision):
        break
    time.sleep(.1)
else:
    raise AssertionError("watcher feedback was not injected")
assert "errorDocs" not in json.dumps(event("PostToolUse", tool_name="Read"))
print("native output")
sys.exit(19)
"#;
    for agent in ["codex", "claude"] {
        executable(&root.join(agent), fixture);
        let absolute_skills = root.join("skills");
        let skills = if agent == "codex" {
            "skills"
        } else {
            absolute_skills.to_str().unwrap()
        };
        let binary = format!("./{agent}");
        let output = launch(
            root,
            &[
                "--skills",
                skills,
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
    }
    let installed: Value =
        serde_json::from_slice(&fs::read(root.join(".codex/hooks.json")).unwrap()).unwrap();
    assert_eq!(
        installed["hooks"]["PostToolUse"][0]["hooks"][0]["command"],
        "another-hook"
    );
    assert!(!installed.to_string().contains("devsk mcp watch"));
    assert_eq!(
        fs::read_dir(root.join("data/devsk/sessions"))
            .unwrap()
            .count(),
        0
    );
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
fn configured_model_uses_session_evidence_and_returns_known_skill() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path();
    catalog(root);
    fs::write(
        root.join("skills/fallback.json"),
        r#"{"name":"fallback","trigger":"every task","always":true}"#,
    )
    .unwrap();
    fs::write(
        root.join("skills/independentIdeas.json"),
        r#"{"name":"independentIdeas","trigger":"optimization","personal":false}"#,
    )
    .unwrap();
    let server = TcpListener::bind("127.0.0.1:0").unwrap();
    server.set_nonblocking(true).unwrap();
    let url = format!("http://{}", server.local_addr().unwrap());
    let review = thread::spawn(move || {
        for _ in 0..80 {
            if let Ok((mut stream, _)) = server.accept() {
                stream
                    .set_read_timeout(Some(Duration::from_secs(3)))
                    .unwrap();
                let mut bytes = Vec::new();
                let mut buffer = [0u8; 2048];
                let body = loop {
                    let length = stream.read(&mut buffer).unwrap();
                    assert_ne!(length, 0);
                    bytes.extend_from_slice(&buffer[..length]);
                    if let Some(offset) = bytes.windows(4).position(|value| value == b"\r\n\r\n") {
                        let headers = String::from_utf8_lossy(&bytes[..offset]);
                        let length: usize = headers
                            .lines()
                            .find_map(|line| {
                                let (key, value) = line.split_once(':')?;
                                key.eq_ignore_ascii_case("content-length")
                                    .then(|| value.trim().parse().unwrap())
                            })
                            .unwrap();
                        if bytes.len() >= offset + 4 + length {
                            break serde_json::from_slice::<Value>(
                                &bytes[offset + 4..offset + 4 + length],
                            )
                            .unwrap();
                        }
                    }
                };
                assert_eq!(body["model"], "fixture-model");
                let evidence = body["messages"][1]["content"].as_str().unwrap();
                assert!(evidence.contains("file edit"));
                assert!(!evidence.contains("private prompt should stay local"));
                let response =
                    json!({"choices":[{"message":{"content":"independentIdeas"}}]}).to_string();
                write!(stream, "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{response}", response.len()).unwrap();
                return;
            }
            thread::sleep(Duration::from_millis(100));
        }
        panic!("watcher did not call the configured model");
    });
    let fixture = r#"#!/usr/bin/env python3
import json, os, subprocess, time
def event(name, **fields):
    payload = json.dumps(dict(hook_event_name=name, session_id="fixture-model", **fields))
    return subprocess.check_output([os.environ["DEVSK_TEST_BINARY"], "__devsk_supervisor_hook"], input=payload.encode())
event("PostToolUse", tool_name="Edit", prompt="private prompt should stay local")
for _ in range(45):
    advice = event("PostToolUse", tool_name="Read")
    assert b"fallback" not in advice
    if b"independentIdeas" in advice:
        break
    time.sleep(.1)
else:
    raise AssertionError("no model follow-up")
"#;
    executable(&root.join("claude"), fixture);
    let output = launch(
        root,
        &[
            "--skills",
            "skills",
            "--provider",
            "custom",
            "--model",
            "fixture-model",
            "--base-url",
            &url,
            "run",
            "./claude",
            "print",
        ],
    );
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
    review.join().unwrap();
}

#[test]
fn model_connection_failure_uses_local_advice() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path();
    catalog(root);
    let unavailable = TcpListener::bind("127.0.0.1:0").unwrap();
    let url = format!("http://{}", unavailable.local_addr().unwrap());
    drop(unavailable);
    executable(
        &root.join("codex"),
        r#"#!/usr/bin/env python3
import json, os, subprocess, time
def event(name, **fields):
    payload = json.dumps(dict(hook_event_name=name, session_id="fallback", **fields))
    return subprocess.check_output([os.environ["DEVSK_TEST_BINARY"], "__devsk_supervisor_hook"], input=payload.encode())
event("PostToolUse", tool_name="Bash", tool_response={"exit_code":1})
for _ in range(35):
    if b"errorDocs" in event("PostToolUse", tool_name="Read"):
        break
    time.sleep(.1)
else:
    raise AssertionError("local fallback was not delivered")
"#,
    );
    let output = launch(
        root,
        &[
            "--skills",
            "skills",
            "--provider",
            "custom",
            "--model",
            "fixture-model",
            "--base-url",
            &url,
            "run",
            "./codex",
            "exec",
        ],
    );
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
    assert!(String::from_utf8_lossy(&output.stderr).contains("could not reach its model"));
}

#[test]
fn interactive_watcher_controls_and_first_prompt_gate() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path();
    catalog(root);
    executable(
        &root.join("codex"),
        r#"#!/usr/bin/env python3
import json, os, subprocess, time
def event(name, **fields):
    payload = json.dumps(dict(hook_event_name=name, session_id=session, **fields))
    return subprocess.check_output(
        [os.environ["DEVSK_TEST_BINARY"], "__devsk_supervisor_hook"],
        input=payload.encode(),
    )
session = "first"
event("SessionStart")
print("agent ready", flush=True)
while True:
    action = input()
    if action == "quit":
        raise SystemExit(19)
    if action == "new":
        session = "second"
    if action == "prompt":
        event("UserPromptSubmit", prompt="Repair a build")
    if action == "size":
        print(f"agent width: {os.get_terminal_size().columns}", flush=True)
    if action == "fail":
        event("PostToolUse", tool_name="Bash", tool_response={"exit_code": 1})
    if action == "read":
        suggestion = event("PostToolUse", tool_name="Read")
        print("advice delivered" if b"errorDocs" in suggestion else "no advice", flush=True)
    if action == "read-wait":
        for _ in range(30):
            if b"errorDocs" in event("PostToolUse", tool_name="Read"):
                print(f"advice for {session}", flush=True)
                break
            time.sleep(.1)
"#,
    );
    let output = Command::new("python3")
        .arg("-c")
        .arg(
            r#"
import fcntl, json, os, pathlib, pty, select, struct, subprocess, termios, threading, time
from http.server import BaseHTTPRequestHandler, HTTPServer
root = pathlib.Path.cwd()
settings = root / "data/devsk/providers/config.json"
settings.parent.mkdir(parents=True)

def run(config, exercise, columns=100):
    settings.write_text(json.dumps(config))
    master, slave = pty.openpty()
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 24, columns, 0, 0))
    original = termios.tcgetattr(slave)
    binary = os.environ["DEVSK_TEST_BINARY"]
    proc = subprocess.Popen(
        [binary, "--skills", "skills", "run", "./codex"],
        stdin=slave, stdout=slave, stderr=slave,
        env={**os.environ, "TERM": "xterm-256color"},
    )
    received = b""
    all_output = b""
    def expect(*needles):
        nonlocal received, all_output
        deadline = time.monotonic() + 5
        while not all(needle in received for needle in needles):
            if time.monotonic() >= deadline:
                raise AssertionError((needles, received))
            if select.select([master], [], [], .05)[0]:
                chunk = os.read(master, 8192)
                received += chunk
                all_output += chunk
        end = max(received.index(needle) + len(needle) for needle in needles)
        received = received[end:]
    try:
        exercise(expect, lambda data: os.write(master, data))
        os.write(master, b"quit\n")
        assert proc.wait(timeout=5) == 19
        assert termios.tcgetattr(slave) == original
        while select.select([master], [], [], 0)[0]:
            all_output += os.read(master, 8192)
        return all_output
    finally:
        if proc.poll() is None:
            proc.terminate()
            proc.wait(timeout=5)
        os.close(slave)
        os.close(master)

def immediate(expect, send):
    expect(b"Watching activity (local checks)")
    send(b"size\n")
    expect(b"agent width: 66")

def deferred(expect, send):
    expect(b"Waiting for the first prompt", b"agent ready")
    send(b"prompt\n")
    expect(b"Prompt confirmed by agent hook")
    send(b"fail\n")
    expect(b"Local check suggests errorDocs")
    send(b"read-wait\n")
    expect(b"advice for first")
    send(b"\x1b[19~")
    expect(b"Paused (F7 to resume)")
    send(b"new\nfail\nread\n")
    expect(b"no advice")
    send(b"\x1b[18~")
    expect(b"Watching agent activity")
    send(b"fail\n")
    expect(b"Local check suggests errorDocs")
    send(b"read-wait\n")
    expect(b"advice for second")

def manually_start(expect, send):
    expect(b"Waiting for the first prompt")
    send(b"\x1b[18~")
    expect(b"Watcher started manually")

def fallback_turn_hook(expect, send):
    expect(b"agent ready")
    send(b"\n")
    expect(b"Input sent. Awaiting hook")
    send(b"fail\n")
    expect(b"Local check suggests errorDocs")

assert b"DevSK controls" in run({}, immediate)
def stacked(expect, send):
    expect(b"\x1b[17;1H\x1b[0;1;30;46mDevSK watcher")
    send(b"size\n")
    expect(b"agent width: 64")
run({}, stacked, columns=64)
hidden_menu = run({"watcher_start": "first_prompt", "show_top_left_menu": False}, deferred)
assert b"DevSK controls" not in hidden_menu
run({"watcher_start": "first_prompt"}, manually_start)
run({"watcher_start": "first_prompt"}, fallback_turn_hook)

class ModelHandler(BaseHTTPRequestHandler):
    def do_POST(self):
        request = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        assert request["model"] == "fixture-model"
        time.sleep(.2)
        self.send_response(self.server.response_status)
        self.end_headers()
        self.wfile.write(b'{"choices":[{"message":{"content":"OK"}}]}')

with HTTPServer(("127.0.0.1", 0), ModelHandler) as server:
    model_thread = threading.Thread(target=server.serve_forever, daemon=True)
    model_thread.start()
    config = {"watcher_start": "first_prompt", "provider": "custom", "model": "fixture-model",
              "base_url": f"http://127.0.0.1:{server.server_port}"}
    def model_activity(expect, send):
        expect(b"agent ready")
        send(b"prompt\n")
        expect(b"Requesting review from")
        expect(b"Model replied: no skill")
    server.response_status = 200
    run(config, model_activity)
    def model_error(expect, send):
        expect(b"agent ready")
        send(b"prompt\n")
        expect(b"Model request failed: HTTP 429")
        expect(b"Model unavailable. Using local")
    server.response_status = 429
    run(config, model_error)
    server.shutdown()
"#,
        )
        .current_dir(root)
        .env("HOME", root)
        .env("XDG_DATA_HOME", root.join("data"))
        .env("CODEX_HOME", root.join(".codex"))
        .env("DEVSK_TEST_BINARY", BINARY)
        .env_remove("DEVSK_PROVIDER")
        .env_remove("DEVSK_API_KEY")
        .env_remove("OPENROUTER_API_KEY")
        .output()
        .unwrap();
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
}
