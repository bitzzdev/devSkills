use crate::catalog::Catalog;
use crate::hooks::Event;
use crate::model::Model;
use serde_json::Value;
use std::collections::{HashMap, HashSet, VecDeque};
use std::fs::{self, File, OpenOptions};
use std::io::{self, Read, Seek, SeekFrom, Write};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, Ordering};
use std::thread;
use std::time::{Duration, Instant};

#[derive(Default)]
struct Session {
    transcript: Option<PathBuf>,
    transcript_stamp: Option<(u64, std::time::SystemTime)>,
    conversation: String,
    prompt: String,
    topics: Vec<&'static str>,
    read: HashSet<String>,
    warned: HashSet<String>,
    recent: VecDeque<&'static str>,
    last_model: Option<Instant>,
    verified: bool,
    needs_review: bool,
    fallback: VecDeque<(String, &'static str)>,
}

pub fn paused(dir: &Path) -> bool {
    dir.join("monitor-paused").exists()
}

pub fn waiting(dir: &Path) -> bool {
    dir.join("monitor-waiting").exists()
        && !dir.join("first-prompt").exists()
        && !dir.join("monitor-started").exists()
}

pub fn set_status(dir: &Path, message: &str) {
    if let Ok(mut file) = tempfile::NamedTempFile::new_in(dir) {
        if file.write_all(message.as_bytes()).is_ok() {
            let _ = file.persist(dir.join("status"));
        }
    }
    activity(dir, message);
}

pub fn activity(dir: &Path, message: &str) {
    if let Ok(mut log) = OpenOptions::new()
        .create(true)
        .append(true)
        .open(dir.join("activity"))
    {
        let safe: String = message
            .chars()
            .filter(|character| !character.is_control())
            .take(240)
            .collect();
        let _ = writeln!(log, "{safe}");
    }
}

fn read_transcript(path: &Path) -> io::Result<String> {
    let mut file = File::open(path)?;
    if !file.metadata()?.is_file() {
        return Ok(String::new());
    }
    let offset = file.metadata()?.len().saturating_sub(64 * 1024);
    file.seek(SeekFrom::Start(offset))?;
    let mut buffer = Vec::new();
    file.take(64 * 1024).read_to_end(&mut buffer)?;
    let bytes = String::from_utf8_lossy(&buffer);
    let mut messages = VecDeque::new();
    for line in bytes.lines().skip(usize::from(offset > 0)) {
        let Ok(data) = serde_json::from_str::<Value>(line) else {
            continue;
        };
        let message = if data["type"] == "response_item" && data["payload"]["type"] == "message" {
            &data["payload"]
        } else if data["type"] == "user" || data["type"] == "assistant" {
            &data["message"]
        } else {
            continue;
        };
        let Some(role @ ("user" | "assistant")) = message["role"].as_str() else {
            continue;
        };
        let mut pieces = Vec::new();
        if let Some(text) = message["content"].as_str() {
            pieces.push(text);
        } else if let Some(blocks) = message["content"].as_array() {
            for block in blocks {
                if matches!(
                    block["type"].as_str(),
                    Some("text" | "input_text" | "output_text")
                ) {
                    if let Some(text) = block["text"].as_str() {
                        pieces.push(text);
                    }
                }
            }
        }
        let rendered = pieces.join(" ");
        if !rendered.is_empty() {
            messages.push_back(format!(
                "{role}: {}",
                rendered.chars().take(900).collect::<String>()
            ));
            if messages.len() > 8 {
                messages.pop_front();
            }
        }
    }
    Ok(messages.into_iter().collect::<Vec<_>>().join("\n"))
}

fn redact(text: &str) -> String {
    // Drop lines likely to contain credentials. Raw transcripts are never sent unless the user opts in.
    text.lines()
        .filter_map(|line| {
            let lower = line.to_ascii_lowercase();
            if [
                "password",
                "secret",
                "api_key",
                "api key",
                "authorization",
                "bearer ",
                "private key",
                "access_token",
                "refresh_token",
                "sk-",
                "ghp_",
                "github_pat_",
                "glpat-",
            ]
            .iter()
            .any(|word| lower.contains(word))
                || line.split_whitespace().any(|word| {
                    word.len() > 35
                        && word
                            .bytes()
                            .all(|byte| byte.is_ascii_alphanumeric() || b"_-/+=".contains(&byte))
                })
            {
                None
            } else {
                Some(line)
            }
        })
        .collect::<Vec<_>>()
        .join("\n")
}

fn record_reads(event: &Event, session: &mut Session, catalog: &Catalog) {
    for (name, skill) in &catalog.skills {
        let direct = skill.path.to_string_lossy();
        let relative = format!("/{name}/SKILL.md");
        let json = format!("skills/{name}.json");
        let cli = format!("devsk skill {name}");
        if event.reads.contains(direct.as_ref())
            || event.reads.contains(&json)
            || event.reads.contains(&relative)
            || event.reads.trim() == cli
        {
            session.read.insert(name.to_owned());
        }
    }
}

fn advise(
    dir: &Path,
    id: &str,
    session: &mut Session,
    catalog: &Catalog,
    name: &str,
    reason: &str,
) -> bool {
    let Some(skill) = catalog.skills.get(name) else {
        return false;
    };
    let pending = dir.join(format!("advice-{id}"));
    if paused(dir)
        || skill.personal
        || session.read.contains(name)
        || session.warned.contains(name)
        || pending.exists()
    {
        return false;
    }
    let message = format!(
        "DevSK watcher: {reason} Read {} and apply the relevant steps to the current request before continuing.",
        skill.path.display()
    );
    if let Ok(mut file) = tempfile::NamedTempFile::new_in(dir) {
        if file.write_all(message.as_bytes()).is_ok() && file.persist(&pending).is_ok() {
            session.warned.insert(name.to_owned());
            return true;
        }
    }
    false
}

fn record_event(event: Event, session: &mut Session, catalog: &Catalog) {
    if event.name == "UserPromptSubmit" {
        session.needs_review = true;
    }
    if let Some(path) = event.transcript.clone() {
        session.transcript = Some(path);
    }
    if !event.prompt.is_empty() {
        session.prompt.clone_from(&event.prompt);
        let prompt = event.prompt.to_ascii_lowercase();
        session.topics = [
            (
                "performance optimization",
                &["optimiz", "performance", "profil"][..],
            ),
            (
                "user interface",
                &["ui ", "layout", "website", "responsive"][..],
            ),
            ("documentation", &["readme", "document", "docs"][..]),
            (
                "release or deployment",
                &["deploy", "pre-prod", "release"][..],
            ),
            (
                "Minecraft modding",
                &["minecraft", "fabric", "modrinth"][..],
            ),
        ]
        .into_iter()
        .filter(|(_, words)| words.iter().any(|word| prompt.contains(word)))
        .map(|(topic, _)| topic)
        .collect();
    }
    record_reads(&event, session, catalog);
    if event.edited {
        session.verified = false;
    }
    session.verified |= event.verified;
    let detected = if event.failed {
        Some("a tool failure")
    } else if event.commit {
        Some("a commit or push command")
    } else if event.edited {
        Some("a file edit")
    } else {
        None
    };
    if let Some(label) = detected {
        session.needs_review = true;
        session.recent.push_back(label);
        if session.recent.len() > 16 {
            session.recent.pop_front();
        }
    }
    let mut add_fallback = |name: &str, reason| {
        if catalog.skills.contains_key(name)
            && !session.read.contains(name)
            && !session.warned.contains(name)
            && !session.fallback.iter().any(|(stored, _)| stored == name)
        {
            session.fallback.push_back((name.to_owned(), reason));
        }
    };
    if event.failed {
        for name in ["errorDocs", "error-docs-lookup"] {
            add_fallback(name, "A tool reported a failure.");
        }
    }
    if event.commit && !session.verified {
        for name in ["credentialSafety", "credential-safety"] {
            add_fallback(
                name,
                "A commit or push was attempted without an observed verification step.",
            );
        }
    }
    if event.edited {
        for (name, skill) in &catalog.skills {
            if skill.always {
                add_fallback(
                    name,
                    "The session started editing and has no observed read of this required skill.",
                );
            }
        }
    }
}

fn update_transcript(session: &mut Session) -> bool {
    let Some(path) = &session.transcript else {
        return false;
    };
    let Ok(metadata) = fs::metadata(path) else {
        return false;
    };
    let Ok(modified) = metadata.modified() else {
        return false;
    };
    let stamp = (metadata.len(), modified);
    if session.transcript_stamp == Some(stamp) {
        return false;
    }
    let Ok(conversation) = read_transcript(path) else {
        return false;
    };
    let changed = session.conversation != conversation;
    session.conversation = conversation;
    session.transcript_stamp = Some(stamp);
    changed
}

pub fn run(
    dir: &Path,
    catalog: &Catalog,
    model: Option<&Model>,
    stop: &AtomicBool,
    terminal: bool,
) {
    let skills = catalog
        .skills
        .iter()
        .filter(|(_, skill)| !skill.personal)
        .map(|(name, skill)| {
            format!(
                "{name}: {}",
                skill.trigger.chars().take(250).collect::<String>()
            )
        })
        .collect::<Vec<_>>()
        .join("\n");
    let mut sessions = HashMap::<String, Session>::new();
    while !stop.load(Ordering::Relaxed) {
        if paused(dir) || waiting(dir) {
            thread::sleep(Duration::from_millis(125));
            continue;
        }
        let mut events = fs::read_dir(dir)
            .into_iter()
            .flatten()
            .flatten()
            .filter(|entry| entry.file_name().to_string_lossy().starts_with("event-"))
            .map(|entry| entry.path())
            .collect::<Vec<_>>();
        events.sort();
        for path in events.into_iter().take(100) {
            if let Ok(event) = fs::read(&path)
                .and_then(|data| serde_json::from_slice::<Event>(&data).map_err(io::Error::other))
            {
                let observation = match event.name.as_str() {
                    "UserPromptSubmit" => Some("Prompt confirmed by agent hook"),
                    "PostToolUseFailure" => Some("Agent reported a tool failure"),
                    "PostToolUse" if event.failed => Some("Agent reported a tool failure"),
                    "PostToolUse" if event.edited => Some("Agent edited a file"),
                    "PostToolUse" if !event.reads.is_empty() => Some("Agent read a file"),
                    "PostToolUse" => Some("Agent completed a tool call"),
                    "Stop" => Some("Agent reached the end of a turn"),
                    _ => None,
                };
                if let Some(observation) = observation {
                    activity(dir, observation);
                }
                let session = sessions.entry(event.session.clone()).or_default();
                record_event(event, session, catalog);
            }
            let _ = fs::remove_file(path);
        }
        for (id, session) in &mut sessions {
            let changed = update_transcript(session);
            session.needs_review |= changed && !session.recent.is_empty();
            if stop.load(Ordering::Relaxed) || paused(dir) {
                break;
            }
            if dir.join(format!("advice-{id}")).exists() {
                continue;
            }
            let mut model_failed = false;
            if let Some(model) = model {
                if session.needs_review {
                    if session
                        .last_model
                        .is_some_and(|last| last.elapsed() < Duration::from_secs(2))
                    {
                        continue;
                    }
                    session.last_model = Some(Instant::now());
                    session.needs_review = false;
                    let evidence = format!(
                        "Task topics: {:?}\nActions: {:?}\nObserved skill reads: {:?}",
                        session.topics, session.recent, session.read
                    );
                    let conversation = if model.share_transcript {
                        redact(&format!(
                            "Latest prompt: {}\n{}",
                            session.prompt, session.conversation
                        ))
                    } else {
                        String::new()
                    };
                    set_status(dir, &format!("Requesting review from {}", model.name));
                    let decision = model.review(&skills, &evidence, &conversation);
                    if stop.load(Ordering::Relaxed) || paused(dir) {
                        session.needs_review = true;
                        set_status(dir, "Watching agent activity");
                        break;
                    }
                    model_failed = decision.is_err();
                    let response = match &decision {
                        Ok(None) => "Model replied: no skill suggestion".to_owned(),
                        Ok(Some(skill))
                            if catalog
                                .skills
                                .get(skill)
                                .is_some_and(|skill| !skill.personal) =>
                        {
                            format!("Model replied: {skill}")
                        }
                        Ok(Some(_)) => "Model replied without a valid skill identifier".to_owned(),
                        Err(error) => format!("Model request failed: {error}"),
                    };
                    activity(dir, &response);
                    if let Ok(Some(skill)) = decision {
                        if advise(
                            dir,
                            id,
                            session,
                            catalog,
                            &skill,
                            "The skill reviewer flagged a possible missed step.",
                        ) {
                            set_status(dir, &format!("Model suggests {skill}"));
                            if !terminal {
                                eprintln!("DevSK watcher suggested {skill}.");
                            }
                            session.fallback.clear();
                            continue;
                        }
                    }
                    if model_failed {
                        set_status(dir, "Model unavailable. Using local checks.");
                        if !terminal {
                            eprintln!("DevSK watcher could not reach its model. Local checks are still active.");
                        }
                    } else {
                        set_status(dir, "Model review found no new suggestion");
                    }
                }
            }
            while let Some((skill, reason)) = session.fallback.pop_front() {
                if advise(dir, id, session, catalog, &skill, reason) {
                    let source = if model_failed {
                        "Model offline. Local"
                    } else {
                        "Local check"
                    };
                    set_status(dir, &format!("{source} suggests {skill}"));
                    if !terminal {
                        eprintln!("DevSK watcher suggested {skill}.");
                    }
                    break;
                }
            }
        }
        thread::sleep(Duration::from_millis(125));
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn transcript_filters_tool_outputs_and_redacts_credentials() {
        let mut file = tempfile::NamedTempFile::new().unwrap();
        writeln!(file, "{}", serde_json::json!({"type":"assistant","message":{"role":"assistant","content":[{"type":"text","text":"Planning the change"},{"type":"tool_use","input":{"token":"private output"}}]}})).unwrap();
        writeln!(file, "{}", serde_json::json!({"type":"response_item","payload":{"type":"message","role":"user","content":[{"type":"input_text","text":"Review this"}]}})).unwrap();
        let conversation = read_transcript(file.path()).unwrap();
        assert!(conversation.contains("Planning the change"));
        assert!(conversation.contains("Review this"));
        assert!(!conversation.contains("private output"));
        assert_eq!(redact("safe words\napi_key=do-not-send"), "safe words");
    }
}
