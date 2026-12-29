use crate::catalog::Catalog;
use crate::model::Model;
use std::collections::{BTreeSet, HashSet};
use std::fs::{self, OpenOptions};
use std::io::{self, Read, Write};
use std::path::Path;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Mutex;
use std::thread;
use std::time::{Duration, Instant};

#[derive(Default)]
struct Evidence {
    signals: BTreeSet<&'static str>,
    excerpt: String,
    revision: u64,
    updated_at: Option<Instant>,
}

pub struct Observation {
    evidence: Mutex<Evidence>,
    share_excerpt: bool,
}

impl Observation {
    pub fn new(share_excerpt: bool) -> Self {
        Self {
            evidence: Mutex::new(Evidence::default()),
            share_excerpt,
        }
    }

    pub fn submitted(&self) {
        let mut evidence = self.evidence.lock().unwrap();
        evidence.signals.insert("Input sent to the agent");
        evidence.revision += 1;
        evidence.updated_at = Some(Instant::now());
    }

    pub fn output(&self, text: &str) {
        let text = text
            .chars()
            .rev()
            .take(3600)
            .collect::<Vec<_>>()
            .into_iter()
            .rev()
            .collect::<String>();
        let lower = text.to_ascii_lowercase();
        let mut evidence = self.evidence.lock().unwrap();
        for (signal, candidates) in [
            (
                "Possible tool failure",
                &[
                    "error:",
                    "exit code 1",
                    "exited with code 1",
                    "command failed",
                ][..],
            ),
            (
                "File edit activity",
                &["apply_patch", "edited ", "updated file", "modified file"][..],
            ),
            ("Commit or push activity", &["git commit", "git push"][..]),
            (
                "Verification activity",
                &["devsk verify", "test result: ok"][..],
            ),
            (
                "Files explored",
                &["explored file", "looked at", "read file"][..],
            ),
            (
                "Performance work",
                &["performance", "optimization", "profiling"][..],
            ),
            (
                "User interface work",
                &["responsive layout", "user interface", "accessibility"][..],
            ),
            ("Documentation work", &["readme", "documentation"][..]),
            (
                "Minecraft work",
                &["minecraft", "modrinth", "fabric mod"][..],
            ),
        ] {
            if candidates.iter().any(|keyword| lower.contains(keyword))
                && evidence.signals.insert(signal)
            {
                evidence.revision += 1;
                evidence.updated_at = Some(Instant::now());
            }
        }
        if self.share_excerpt {
            evidence.excerpt = redact(&text);
        }
    }
}

pub fn relay(
    mut input: impl Read,
    mut output: impl Write,
    observation: &Observation,
    dir: &Path,
) -> io::Result<()> {
    let mut buffer = [0; 8192];
    let mut recent = Vec::new();
    loop {
        let count = input.read(&mut buffer)?;
        if count == 0 {
            return Ok(());
        }
        output.write_all(&buffer[..count])?;
        output.flush()?;
        recent.extend_from_slice(&buffer[..count]);
        if recent.len() > 8192 {
            recent.drain(..recent.len() - 8192);
        }
        if !paused(dir) {
            observation.output(&String::from_utf8_lossy(&recent));
        }
    }
}

pub fn paused(dir: &Path) -> bool {
    dir.join("monitor-paused").exists()
}

pub fn pause(dir: &Path) -> io::Result<()> {
    fs::write(dir.join("monitor-paused"), "")?;
    let stamp = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .unwrap_or_default();
    fs::write(dir.join("pause-generation"), stamp.as_nanos().to_string())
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

pub fn run(
    dir: &Path,
    catalog: &Catalog,
    model: Option<&Model>,
    stop: &AtomicBool,
    terminal: bool,
    observation: &Observation,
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
    let mut warned = HashSet::new();
    let mut seen = 0;
    let mut checked = false;
    let mut last_review = Instant::now() - Duration::from_secs(3);

    while !stop.load(Ordering::Relaxed) {
        if paused(dir) {
            thread::sleep(Duration::from_millis(125));
            continue;
        }
        let generation = fs::read(dir.join("pause-generation")).ok();
        let active = || {
            !stop.load(Ordering::Relaxed)
                && !paused(dir)
                && generation == fs::read(dir.join("pause-generation")).ok()
        };
        if let Some(model) = model.filter(|_| !checked) {
            set_status(dir, &format!("Checking watcher model {}", model.name));
            let result = model.check();
            if !active() {
                activity(dir, "Model check result ignored after pause or exit");
                continue;
            }
            checked = true;
            match result {
                Ok(()) => set_status(dir, "Watcher model replied successfully"),
                Err(error) => set_status(dir, &format!("Watcher model check failed: {error}")),
            }
        }
        let observation = {
            let evidence = observation.evidence.lock().unwrap();
            (evidence.revision != seen
                && last_review.elapsed() >= Duration::from_secs(3)
                && evidence
                    .updated_at
                    .is_some_and(|stamp| stamp.elapsed() >= Duration::from_millis(250)))
            .then(|| {
                (
                    evidence.revision,
                    evidence.signals.clone(),
                    evidence.excerpt.clone(),
                )
            })
        };
        if let Some((revision, signals, excerpt)) = observation {
            seen = revision;
            last_review = Instant::now();
            let mut suggestion = None;
            if let Some(model) = model {
                set_status(dir, &format!("Requesting review from {}", model.name));
                let evidence = format!("Observed signals from the wrapped terminal: {signals:?}. Treat these as clues. A skill read cannot be assumed from terminal activity.");
                let result = model.review(&skills, &evidence, &excerpt);
                if !active() {
                    activity(dir, "Model review result ignored after pause or exit");
                    continue;
                }
                match result {
                    Ok(Some(name))
                        if catalog
                            .skills
                            .get(&name)
                            .is_some_and(|skill| !skill.personal) =>
                    {
                        activity(dir, &format!("Model replied: {name}"));
                        if !warned.contains(&name) {
                            suggestion = Some(name);
                        }
                    }
                    Ok(_) => set_status(dir, "Model replied with no new skill suggestion"),
                    Err(error) => {
                        set_status(
                            dir,
                            &format!("Model review failed: {error}. Using local checks."),
                        );
                        if !terminal {
                            eprintln!("DevSK watcher review failed: {error}");
                        }
                    }
                }
            }
            if suggestion.is_none() {
                let candidates: &[&str] = if signals.contains("Possible tool failure") {
                    &["errorDocs", "error-docs-lookup"]
                } else if signals.contains("Commit or push activity")
                    && !signals.contains("Verification activity")
                {
                    &["credentialSafety", "credential-safety"]
                } else {
                    &[]
                };
                suggestion = candidates
                    .iter()
                    .copied()
                    .chain(
                        catalog
                            .skills
                            .iter()
                            .filter(|(_, skill)| {
                                skill.always && signals.contains("File edit activity")
                            })
                            .map(|(name, _)| name.as_str()),
                    )
                    .find(|name| {
                        !warned.contains(*name)
                            && catalog
                                .skills
                                .get(*name)
                                .is_some_and(|skill| !skill.personal)
                    })
                    .map(str::to_owned);
            }
            if let Some(name) = suggestion.filter(|_| active()) {
                let skill = &catalog.skills[&name];
                let message = format!("Suggested skill {name}. Read {}", skill.path.display());
                set_status(dir, &message);
                if !terminal {
                    eprintln!("DevSK watcher: {message}");
                }
                warned.insert(name);
            }
        }
        thread::sleep(Duration::from_millis(125));
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn extracts_only_selected_activity_without_transcript_sharing() {
        let observation = Observation::new(false);
        observation.output("error: build failed\nprivate conversation");
        let evidence = observation.evidence.lock().unwrap();
        assert!(evidence.signals.contains("Possible tool failure"));
        assert!(evidence.excerpt.is_empty());
        assert_eq!(redact("safe words\napi_key=do-not-send"), "safe words");
    }
}
