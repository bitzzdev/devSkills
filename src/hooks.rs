use serde_json::Value;
use std::fs;
use std::io::{self, Write};
use std::path::Path;

fn watcher_hook(entry: &Value) -> bool {
    entry["command"].as_str().is_some_and(|command| {
        command.ends_with(" __devsk_supervisor_hook")
            || matches!(command, "devsk mcp watch" | "devsk mcp notify")
    })
}

pub fn remove_watcher_hooks(path: &Path) -> io::Result<()> {
    let path = if path.is_symlink() {
        path.canonicalize()?
    } else {
        path.to_path_buf()
    };
    let contents = match fs::read(&path) {
        Ok(contents) => contents,
        Err(error) if error.kind() == io::ErrorKind::NotFound => return Ok(()),
        Err(error) => return Err(error),
    };
    let mut config: Value = serde_json::from_slice(&contents).map_err(io::Error::other)?;
    let original = config.clone();
    if let Some(hooks) = config.get_mut("hooks").and_then(Value::as_object_mut) {
        hooks.retain(|_, event| {
            let Some(groups) = event.as_array_mut() else {
                return true;
            };
            groups.retain_mut(|group| {
                if watcher_hook(group) {
                    return false;
                }
                if let Some(commands) = group.get_mut("hooks").and_then(Value::as_array_mut) {
                    let before = commands.len();
                    commands.retain(|entry| !watcher_hook(entry));
                    return before == commands.len() || !commands.is_empty();
                }
                true
            });
            !groups.is_empty()
        });
        if hooks.is_empty() {
            if let Some(object) = config.as_object_mut() {
                object.remove("hooks");
            }
        }
    }
    if config == original {
        return Ok(());
    }
    let parent = path
        .parent()
        .ok_or_else(|| io::Error::other("invalid hook config path"))?;
    let mut file = tempfile::NamedTempFile::new_in(parent)?;
    file.as_file()
        .set_permissions(fs::metadata(&path)?.permissions())?;
    serde_json::to_writer_pretty(&mut file, &config).map_err(io::Error::other)?;
    file.write_all(b"\n")?;
    file.persist(path)?;
    Ok(())
}
