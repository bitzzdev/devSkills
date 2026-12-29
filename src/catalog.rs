use serde_json::Value;
use std::collections::hash_map::DefaultHasher;
use std::collections::BTreeMap;
use std::fs::{self, OpenOptions};
use std::hash::{Hash, Hasher};
use std::io;
use std::os::fd::AsRawFd;
use std::path::{Path, PathBuf};
use std::process::{Command, Output};

pub const DEFAULT_SOURCE: &str = "https://github.com/bitzzdev/devSkills.git";

#[derive(Clone)]
pub struct Skill {
    pub path: PathBuf,
    pub trigger: String,
    pub always: bool,
    pub personal: bool,
}

pub struct Catalog {
    pub root: PathBuf,
    pub skills: BTreeMap<String, Skill>,
    pub context: String,
}

fn invalid(message: &str) -> io::Error {
    io::Error::new(io::ErrorKind::InvalidInput, message)
}

fn git(directory: &Path, arguments: &[&str]) -> io::Result<Output> {
    let output = Command::new("git")
        .args(arguments)
        .current_dir(directory)
        .env("GIT_TERMINAL_PROMPT", "0")
        .env("GIT_ALLOW_PROTOCOL", "https:ssh:file")
        .output()?;
    if output.status.success() {
        Ok(output)
    } else {
        Err(io::Error::other(format!(
            "skills Git operation failed ({})",
            arguments[0]
        )))
    }
}

pub fn resolve(source: &str, data: &Path, offline: bool) -> io::Result<PathBuf> {
    let path = Path::new(source);
    if path.is_dir() {
        return path.canonicalize();
    }
    if !source.starts_with("https://")
        && !source.starts_with("ssh://")
        && !source.starts_with("git@")
        && !source.starts_with("file://")
    {
        return Err(invalid(
            "skills source must be a directory or an HTTPS, SSH, or file Git URL",
        ));
    }

    fs::create_dir_all(data)?;
    let mut hash = DefaultHasher::new();
    source.hash(&mut hash);
    let key = format!("source-{:016x}", hash.finish());
    let cache = data.join(&key);
    let lock = OpenOptions::new()
        .create(true)
        .write(true)
        .truncate(false)
        .open(data.join(format!("{key}.lock")))?;
    // SAFETY: the file descriptor remains open until this function returns.
    if unsafe { libc::flock(lock.as_raw_fd(), libc::LOCK_EX) } != 0 {
        return Err(io::Error::last_os_error());
    }
    if !cache.exists() {
        if offline {
            // Recognize the cache created by the previous launcher.
            let legacy = data.parent().unwrap_or(data).join("skills-repo");
            let origin = git(&legacy, &["remote", "get-url", "origin"])?;
            if String::from_utf8_lossy(&origin.stdout).trim() == source {
                return legacy.canonicalize();
            }
            return Err(invalid(
                "skills source has no local checkout. Run once without --no-clone",
            ));
        }
        let staging = tempfile::tempdir_in(data)?;
        let target = staging.path().join("checkout");
        let target = target
            .to_str()
            .ok_or_else(|| invalid("invalid cache location"))?;
        git(data, &["clone", "--quiet", "--", source, target])?;
        fs::rename(target, &cache)?;
    } else if !offline {
        let origin = git(&cache, &["remote", "get-url", "origin"])?;
        if String::from_utf8_lossy(&origin.stdout).trim() != source {
            return Err(invalid("cached skills checkout has a different origin"));
        }
        let status = git(&cache, &["status", "--porcelain"])?;
        if status.stdout.is_empty() {
            git(&cache, &["pull", "--quiet", "--ff-only", "--no-rebase"])?;
        } else {
            eprintln!("DevSK is using the skills cache with local edits.");
        }
    }
    cache.canonicalize()
}

fn valid_name(name: &str) -> bool {
    !name.is_empty()
        && name
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || byte == b'-' || byte == b'_')
}

fn text(path: &Path) -> Option<String> {
    (fs::metadata(path).ok()?.len() <= 128 * 1024)
        .then(|| fs::read_to_string(path).ok())
        .flatten()
}

impl Catalog {
    pub fn load(root: PathBuf) -> io::Result<Self> {
        let directory = if root.join("skills").is_dir() {
            root.join("skills")
        } else {
            root.clone()
        };
        let mut skills = BTreeMap::new();
        for item in fs::read_dir(&directory)? {
            let item = item?;
            let path = item.path();
            if item.file_type()?.is_symlink() {
                continue;
            }
            if let Some(name) = path.file_stem().and_then(|name| name.to_str()) {
                if path
                    .extension()
                    .is_some_and(|extension| extension == "json")
                    && valid_name(name)
                {
                    let Some(value) =
                        text(&path).and_then(|data| serde_json::from_str::<Value>(&data).ok())
                    else {
                        continue;
                    };
                    if value["name"].as_str() != Some(name) {
                        continue;
                    }
                    let trigger = value["trigger"]
                        .as_str()
                        .or_else(|| value["description"].as_str())
                        .unwrap_or("");
                    let always = value["always"].as_bool().unwrap_or(false)
                        || trigger.eq_ignore_ascii_case("every task")
                        || trigger.to_ascii_lowercase().contains("always-on")
                        || name == "criticalThinking";
                    skills.insert(
                        name.to_owned(),
                        Skill {
                            path,
                            trigger: trigger.to_owned(),
                            always,
                            personal: value["personal"].as_bool().unwrap_or(false),
                        },
                    );
                }
            }
        }
        for item in fs::read_dir(&directory)? {
            let item = item?;
            if !item.file_type()?.is_dir() {
                continue;
            }
            let name = item.file_name().to_string_lossy().into_owned();
            let path = item.path().join("SKILL.md");
            if !valid_name(&name)
                || skills.contains_key(&name)
                || fs::symlink_metadata(&path).is_ok_and(|metadata| metadata.is_symlink())
            {
                continue;
            }
            let Some(data) = text(&path) else { continue };
            let header = data
                .strip_prefix("---\n")
                .and_then(|rest| rest.split_once("\n---"))
                .map(|(header, _)| header)
                .unwrap_or("");
            let trigger = header
                .lines()
                .find_map(|line| line.strip_prefix("description:"))
                .unwrap_or("Read the skill for its trigger.")
                .trim()
                .to_owned();
            skills.insert(
                name,
                Skill {
                    path,
                    trigger,
                    always: header.lines().any(|line| line.trim() == "always: true"),
                    personal: header.lines().any(|line| line.trim() == "personal: true"),
                },
            );
        }
        if skills.is_empty() {
            return Err(invalid("skills source contains no skill definitions"));
        }
        let mut context = String::from("Apply workspace instructions and these DevSK skills for the current task. Read matching skill files before acting.\n");
        if let Some(rules) = text(&root.join("AGENTS.md")) {
            context.extend(rules.chars().take(5500));
        }
        context.push_str("\nSelected skill library (skill, trigger, file):\n");
        let prioritized = skills
            .iter()
            .filter(|(_, skill)| skill.always)
            .chain(skills.iter().filter(|(_, skill)| !skill.always));
        for (name, skill) in prioritized {
            if context.len() >= 12000 {
                context.push_str("Read the selected skills folder for the complete catalog.\n");
                break;
            }
            context.push_str(&format!(
                "- {name}{}{}: {} [{}]\n",
                if skill.always { " (always active)" } else { "" },
                if skill.personal {
                    " (personal, only if applicable)"
                } else {
                    ""
                },
                skill.trigger.chars().take(180).collect::<String>(),
                skill.path.display()
            ));
        }
        Ok(Self {
            root,
            skills,
            context,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn git_source_reuses_and_fast_forwards_its_cache() {
        let root = tempfile::tempdir().unwrap();
        let source = root.path().join("upstream");
        fs::create_dir(&source).unwrap();
        git(&source, &["init", "--quiet", "--initial-branch=release"]).unwrap();
        git(&source, &["config", "user.email", "test@example.com"]).unwrap();
        git(&source, &["config", "user.name", "Test"]).unwrap();
        let skills = source.join("skills/example");
        fs::create_dir_all(&skills).unwrap();
        fs::write(
            skills.join("SKILL.md"),
            "---\nname: example\ndescription: first\n---\n",
        )
        .unwrap();
        git(&source, &["add", "."]).unwrap();
        git(&source, &["commit", "--quiet", "-m", "Initial skills"]).unwrap();
        let url = format!("file://{}", source.display());
        let data = root.path().join("sources");
        let cache = resolve(&url, &data, false).unwrap();
        assert_eq!(
            Catalog::load(cache.clone()).unwrap().skills["example"].trigger,
            "first"
        );
        fs::write(
            skills.join("SKILL.md"),
            "---\nname: example\ndescription: second\n---\n",
        )
        .unwrap();
        git(&source, &["commit", "--quiet", "-am", "Update skills"]).unwrap();
        assert_eq!(resolve(&url, &data, true).unwrap(), cache);
        assert_eq!(
            Catalog::load(cache.clone()).unwrap().skills["example"].trigger,
            "first"
        );
        assert_eq!(resolve(&url, &data, false).unwrap(), cache);
        assert_eq!(
            Catalog::load(cache).unwrap().skills["example"].trigger,
            "second"
        );
    }
}
