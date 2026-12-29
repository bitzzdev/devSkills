use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use std::fs;
use std::io::{self, Read, Write};
use std::path::{Path, PathBuf};
use std::time::{Duration, SystemTime, UNIX_EPOCH};

pub const SESSION_ENV: &str = "DEVSK_SESSION_DIR";

#[derive(Debug, Default, Deserialize, Serialize)]
pub struct Event {
    pub name: String,
    pub session: String,
    pub transcript: Option<PathBuf>,
    pub prompt: String,
    pub reads: String,
    pub edited: bool,
    pub failed: bool,
    pub commit: bool,
    pub verified: bool,
}

pub fn shell_quote(value: &str) -> String {
    format!("'{}'", value.replace('\'', "'\"'\"'"))
}

fn managed(hook: &Value) -> bool {
    hook["command"].as_str().is_some_and(|command| {
        command.ends_with(" __devsk_supervisor_hook")
            || command == "devsk mcp watch"
            || command == "devsk mcp notify"
    })
}

pub fn install(path: &Path, executable: &Path, claude: bool) -> io::Result<()> {
    let path = if path.is_symlink() {
        path.canonicalize()?
    } else {
        path.to_path_buf()
    };
    let bad = || {
        io::Error::new(
            io::ErrorKind::InvalidData,
            "invalid existing native hook configuration",
        )
    };
    let mut config = match fs::read(&path) {
        Ok(contents) => serde_json::from_slice::<Value>(&contents).map_err(|_| bad())?,
        Err(error) if error.kind() == io::ErrorKind::NotFound => json!({}),
        Err(error) => return Err(error),
    };
    let original = config.clone();
    let hooks = config
        .as_object_mut()
        .ok_or_else(bad)?
        .entry("hooks")
        .or_insert_with(|| json!({}))
        .as_object_mut()
        .ok_or_else(bad)?;
    let command = format!(
        "{} __devsk_supervisor_hook",
        shell_quote(
            executable
                .to_str()
                .ok_or_else(|| io::Error::other("invalid hook executable path"))?
        )
    );
    let events = [
        "SessionStart",
        "UserPromptSubmit",
        "PreToolUse",
        "PostToolUse",
        "Stop",
    ];
    for event in events
        .into_iter()
        .chain(claude.then_some("PostToolUseFailure"))
    {
        let entries = hooks
            .entry(event)
            .or_insert_with(|| json!([]))
            .as_array_mut()
            .ok_or_else(bad)?;
        for entry in entries.iter_mut() {
            // Earlier DevSK installers wrote flat entries. Migrate their known commands.
            if let Some(old) = entry["command"].as_str().filter(|command| {
                matches!(
                    *command,
                    "devsk block-push" | "devsk scan ${file}" | "devsk verify --changed"
                )
            }) {
                let mut group = json!({"hooks":[{"type":"command","command":old}]});
                if let Some(matcher) = entry["matcher"].as_str() {
                    group["matcher"] = json!(matcher);
                }
                *entry = group;
            }
            if let Some(commands) = entry["hooks"].as_array_mut() {
                commands.retain(|hook| !managed(hook));
            }
        }
        entries.retain(|entry| {
            !managed(entry) && !entry["hooks"].as_array().is_some_and(Vec::is_empty)
        });
        let entry = json!({ "hooks": [{ "type": "command", "command": command, "timeout": 3 }] });
        entries.push(entry);
    }
    if config == original {
        return Ok(());
    }
    let parent = path.parent().ok_or_else(bad)?;
    fs::create_dir_all(parent)?;
    let mut file = tempfile::NamedTempFile::new_in(parent)?;
    serde_json::to_writer_pretty(&mut file, &config).map_err(io::Error::other)?;
    file.write_all(b"\n")?;
    file.persist(&path)?;
    Ok(())
}

fn bounded(value: Option<&str>, max: usize) -> String {
    value.unwrap_or_default().chars().take(max).collect()
}

fn session_key(value: &Value) -> String {
    let session = value["session_id"].as_str().unwrap_or("default");
    if !session.is_empty()
        && session.len() <= 128
        && session
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || byte == b'-' || byte == b'_')
    {
        session.to_owned()
    } else {
        "default".to_owned()
    }
}

impl Event {
    pub fn from_hook(data: &Value) -> Self {
        let name = bounded(data["hook_event_name"].as_str(), 64);
        let command = data["tool_input"]["command"].as_str().unwrap_or("");
        let file = data["tool_input"]["file_path"]
            .as_str()
            .or_else(|| data["tool_input"]["path"].as_str())
            .unwrap_or("");
        let tool = data["tool_name"].as_str().unwrap_or("");
        let shell = matches!(tool, "Bash" | "exec_command" | "shell" | "Shell");
        let read_tool = matches!(tool, "Read" | "read_file") || tool.ends_with("__read_file");
        let prefix = shell.then(|| command.trim_start()).unwrap_or("");
        // Keep evidence of reads. Other command arguments and tool output stay out of the event queue.
        let reads = if read_tool {
            bounded(Some(file), 1024)
        } else if ["cat ", "sed ", "head ", "less ", "devsk skill "]
            .iter()
            .any(|start| prefix.starts_with(start))
        {
            bounded(Some(prefix), 1024)
        } else {
            String::new()
        };
        let failed = name == "PostToolUseFailure"
            || data["tool_response"]["exit_code"]
                .as_i64()
                .is_some_and(|code| code != 0)
            || data["tool_response"]["isError"].as_bool() == Some(true)
            || data["tool_response"].as_str().is_some_and(|value| {
                value.lines().take(12).any(|line| {
                    line.split_once("exited with code ")
                        .is_some_and(|(_, code)| {
                            code.split_whitespace()
                                .next()
                                .and_then(|value| value.parse::<i64>().ok())
                                .is_some_and(|code| code != 0)
                        })
                })
            });
        Self {
            name,
            session: session_key(data),
            transcript: data["transcript_path"]
                .as_str()
                .filter(|path| {
                    Path::new(path).is_absolute()
                        && Path::new(path)
                            .extension()
                            .is_some_and(|ext| ext == "jsonl")
                })
                .map(PathBuf::from),
            prompt: bounded(data["prompt"].as_str(), 6000),
            reads,
            edited: matches!(tool, "Edit" | "Write" | "MultiEdit" | "apply_patch"),
            failed,
            commit: prefix.starts_with("git commit") || prefix.starts_with("git push"),
            verified: name_is_post(data) && !failed && prefix.starts_with("devsk verify"),
        }
    }
}

fn name_is_post(data: &Value) -> bool {
    data["hook_event_name"] == "PostToolUse"
}

pub fn send(dir: &Path, event: &Event) -> io::Result<()> {
    let mut file = tempfile::NamedTempFile::new_in(dir)?;
    serde_json::to_writer(&mut file, event).map_err(io::Error::other)?;
    let stamp = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or(Duration::ZERO)
        .as_nanos();
    let name = format!(
        "event-{stamp:039}-{}",
        file.path()
            .file_name()
            .unwrap_or_default()
            .to_string_lossy()
    );
    file.persist(dir.join(name))?;
    Ok(())
}

pub fn run() -> io::Result<()> {
    let Some(dir) = std::env::var_os(SESSION_ENV).map(PathBuf::from) else {
        return Ok(());
    };
    if !dir.is_dir() {
        return Ok(());
    }
    let mut input = Vec::new();
    io::stdin().take(2 * 1024 * 1024).read_to_end(&mut input)?;
    let Ok(data) = serde_json::from_slice::<Value>(&input) else {
        return Ok(());
    };
    // Native harnesses also call global hooks inside their subagents.
    if data["agent_id"]
        .as_str()
        .is_some_and(|agent| !agent.is_empty())
    {
        return Ok(());
    }
    let event = Event::from_hook(&data);
    let enabled = !dir.join("monitor-disabled").exists();
    if enabled
        && matches!(
            event.name.as_str(),
            "SessionStart"
                | "UserPromptSubmit"
                | "PreToolUse"
                | "PostToolUse"
                | "PostToolUseFailure"
                | "Stop"
        )
    {
        if fs::OpenOptions::new()
            .write(true)
            .create_new(true)
            .open(dir.join("hook-connected"))
            .is_ok()
        {
            crate::watch::activity(&dir, "Agent hook connected");
        }
        let began_turn = matches!(
            event.name.as_str(),
            "PreToolUse" | "PostToolUse" | "PostToolUseFailure" | "Stop"
        ) && dir.join("input-submitted").exists();
        if crate::watch::waiting(&dir) && (event.name == "UserPromptSubmit" || began_turn) {
            fs::write(dir.join("first-prompt"), "")?;
            if began_turn {
                crate::watch::activity(&dir, "Watcher started on confirmed agent activity");
            }
        }
    }
    let active = enabled && !crate::watch::paused(&dir) && !crate::watch::waiting(&dir);
    if active {
        send(&dir, &event)?;
    }
    let mut context = String::new();
    if event.name == "SessionStart" {
        context = fs::read_to_string(dir.join("context")).unwrap_or_default();
    }
    let on_stop = event.name == "Stop";
    let can_continue = on_stop && data["stop_hook_active"].as_bool() != Some(true);
    let can_inject = matches!(
        event.name.as_str(),
        "SessionStart" | "UserPromptSubmit" | "PostToolUse" | "PostToolUseFailure"
    );
    if active && (can_inject || can_continue) {
        // Rename claims this advice once even if two tool events completed together.
        let pending = dir.join(format!("advice-{}", event.session));
        if let Ok(claim) = tempfile::NamedTempFile::new_in(&dir) {
            if fs::rename(pending, claim.path()).is_ok() {
                let advice = fs::read_to_string(claim.path()).unwrap_or_default();
                if !advice.is_empty() {
                    crate::watch::activity(&dir, "Skill guidance delivered to the agent");
                }
                if can_continue && !advice.is_empty() {
                    println!("{}", json!({"decision":"block","reason":advice}));
                    return Ok(());
                }
                if !advice.is_empty() {
                    context.push('\n');
                    context.push_str(&advice);
                }
            }
        }
    }
    if !context.trim().is_empty() && can_inject {
        println!(
            "{}",
            json!({"hookSpecificOutput":{
                "hookEventName":event.name,"additionalContext":context
            }})
        );
    } else {
        println!("{{}}");
    }
    Ok(())
}
