mod catalog;
mod hooks;
mod model;
mod panes;
mod terminal;
mod watch;

use catalog::{Catalog, DEFAULT_SOURCE};
use model::Model;
use serde_json::{json, Value};
use std::env;
use std::ffi::{OsStr, OsString};
use std::fs;
use std::io::{self, IsTerminal};
use std::os::unix::process::ExitStatusExt;
use std::path::{Path, PathBuf};
use std::process::{Command, ExitCode, ExitStatus, Stdio};
use std::sync::{
    atomic::{AtomicBool, Ordering},
    Arc,
};
use std::thread;
use std::time::Duration;

const HELP: &str = "Usage: devsk [wrapper-options] <agent> [agent args...]\n\
       devsk [wrapper-options] run <agent> [agent args...]\n\
       devsk [wrapper-options] container start <agent> [agent args...]\n\
       devsk container <status|stop> [agent]\n\
       devsk --config | provider | watcher check | init | fetch | update | seed | timer | skills | skill | verify | mcp\n\
Wrapper options go before the agent: --skills PATH_OR_URL (alias --skill-repo),\n\
--provider NAME, --model NAME, --base-url URL, --share-transcript, --no-clone,\n\
--no-monitor, --dry-run. Set DEVSK_API_KEY or the provider's key environment variable.\n";

#[derive(Default, Debug)]
struct Options {
    source: Option<String>,
    provider: Option<String>,
    model: Option<String>,
    base: Option<String>,
    key: Option<String>,
    offline: bool,
    no_monitor: bool,
    share_transcript: bool,
    dry_run: bool,
}

fn bad(message: &str) -> io::Error {
    io::Error::new(io::ErrorKind::InvalidInput, message)
}

fn parse(args: &[OsString]) -> io::Result<(Options, &[OsString])> {
    let mut settings = Options::default();
    let mut i = 0;
    while let Some(argument) = args.get(i).and_then(|arg| arg.to_str()) {
        let destination = match argument {
            "--skills" | "--skill-repo" | "--repo" => &mut settings.source,
            "--provider" => &mut settings.provider,
            "--model" => &mut settings.model,
            "--base-url" => &mut settings.base,
            "--api-key" => &mut settings.key,
            "--no-clone" => {
                settings.offline = true;
                i += 1;
                continue;
            }
            "--no-monitor" => {
                settings.no_monitor = true;
                i += 1;
                continue;
            }
            "--share-transcript" => {
                settings.share_transcript = true;
                i += 1;
                continue;
            }
            "--dry-run" => {
                settings.dry_run = true;
                i += 1;
                continue;
            }
            "--" => {
                i += 1;
                break;
            }
            _ => break,
        };
        i += 1;
        *destination = Some(
            args.get(i)
                .and_then(|arg| arg.to_str())
                .filter(|value| !value.is_empty() && !value.starts_with("--"))
                .ok_or_else(|| bad(&format!("{argument} requires a value")))?
                .to_owned(),
        );
        i += 1;
    }
    Ok((settings, &args[i..]))
}

fn home() -> io::Result<PathBuf> {
    env::var_os("HOME")
        .map(PathBuf::from)
        .ok_or_else(|| bad("HOME is required"))
}

fn app_data() -> io::Result<PathBuf> {
    Ok(env::var_os("XDG_DATA_HOME")
        .map(PathBuf::from)
        .filter(|path| path.is_absolute())
        .unwrap_or(home()?.join(".local/share"))
        .join("devsk"))
}

fn root() -> PathBuf {
    env::var_os("DEVSK_ROOT")
        .map(PathBuf::from)
        .or_else(|| {
            let executable = env::current_exe().ok()?;
            let directory = executable.parent()?;
            if directory.file_name()? != "bin" {
                return None;
            }
            let bundle = directory.parent()?;
            bundle
                .join("install.sh")
                .is_file()
                .then(|| bundle.to_path_buf())
        })
        .unwrap_or_else(|| PathBuf::from(env!("CARGO_MANIFEST_DIR")))
}

fn configuration(data: &Path) -> io::Result<Value> {
    match fs::read(data.join("providers/config.json")) {
        Ok(bytes) => serde_json::from_slice(&bytes).map_err(io::Error::other),
        Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(json!({})),
        Err(error) => Err(error),
    }
}

fn configured(option: Option<String>, variable: &str, value: &Value) -> Option<String> {
    option
        .or_else(|| env::var(variable).ok().filter(|value| !value.is_empty()))
        .or_else(|| {
            value
                .as_str()
                .filter(|value| !value.is_empty())
                .map(str::to_owned)
        })
}

fn watcher_model(options: &Options, config: &Value) -> io::Result<Option<Model>> {
    let name = configured(
        options.provider.clone(),
        "DEVSK_PROVIDER",
        &config["provider"],
    )
    .unwrap_or_else(|| "openrouter".to_owned());
    let providers: Value =
        serde_json::from_str(include_str!("../scripts/devsk-provider/providers.json"))
            .map_err(io::Error::other)?;
    let provider = &providers["providers"][&name];
    let saved_provider = if config["provider"]
        .as_str()
        .is_none_or(|saved| saved == name)
    {
        config
    } else {
        &Value::Null
    };
    let base = configured(
        options.base.clone(),
        "DEVSK_BASE_URL",
        &saved_provider["base_url"],
    )
    .or_else(|| {
        provider["base_url"]
            .as_str()
            .filter(|value| !value.is_empty())
            .map(str::to_owned)
    });
    let model = configured(
        options.model.clone(),
        "DEVSK_MODEL",
        &saved_provider["model"],
    )
    .or_else(|| {
        provider["default_model"]
            .as_str()
            .filter(|value| !value.is_empty())
            .map(str::to_owned)
    });
    let key = options
        .key
        .clone()
        .or_else(|| env::var("DEVSK_API_KEY").ok().filter(|key| !key.is_empty()))
        .or_else(|| {
            provider["auth_env"]
                .as_str()
                .and_then(|name| env::var(name).ok())
                .filter(|key| !key.is_empty())
        })
        .or_else(|| {
            if name == "freegateway" {
                ["FREE_GATEWAY_KEY", "KILO_KEY"]
                    .iter()
                    .find_map(|name| env::var(name).ok().filter(|key| !key.is_empty()))
            } else {
                None
            }
        })
        .or_else(|| {
            saved_provider["api_key"]
                .as_str()
                .filter(|key| !key.is_empty())
                .map(str::to_owned)
        })
        .unwrap_or_default();
    let Some(mut base) = base else {
        return if options.provider.is_some() || options.model.is_some() {
            Err(bad("configure a watcher API base URL"))
        } else {
            Ok(None)
        };
    };
    if name == "freegateway" && base.trim_end_matches('/') == "https://gateway.kilo.ai/api/v1" {
        base = provider["base_url"].as_str().unwrap_or_default().to_owned();
    }
    let endpoint: ureq::http::Uri = base.parse().map_err(|_| bad("invalid watcher API URL"))?;
    let host = endpoint
        .host()
        .ok_or_else(|| bad("watcher API URL needs a host"))?;
    let scheme = endpoint.scheme_str().unwrap_or_default();
    let local = scheme == "http" && matches!(host, "localhost" | "127.0.0.1" | "[::1]" | "::1");
    if (!local && scheme != "https")
        || endpoint
            .authority()
            .is_some_and(|authority| authority.as_str().contains('@'))
        || endpoint.query().is_some()
    {
        return Err(bad(
            "watcher API must use HTTPS or local HTTP without embedded credentials",
        ));
    }
    let mut model = model.ok_or_else(|| bad("configure a watcher model"))?;
    if name == "freegateway" && matches!(model.as_str(), "free/gateway-auto" | "gateway/free-model")
    {
        model = provider["default_model"]
            .as_str()
            .unwrap_or_default()
            .to_owned();
    }
    let public_free_model = name == "freegateway"
        && base.trim_end_matches('/') == "https://ai-gateway.kilo.ai/api/v1"
        && (model == "kilo-auto/free" || model.ends_with(":free"));
    if key.is_empty() && !local && !public_free_model {
        return if options.key.is_some()
            || options.provider.is_some()
            || options.model.is_some()
            || config["provider"].is_string()
        {
            Err(bad("set the configured watcher provider's API key"))
        } else {
            Ok(None)
        };
    }
    Ok(Some(Model {
        name: model,
        base,
        key,
        share_transcript: options.share_transcript || config["share_transcript"] == true,
    }))
}

fn delegate(program: &str, script: &str, args: &[OsString]) -> io::Result<i32> {
    let status = Command::new(program)
        .arg(root().join(script))
        .args(args)
        .status()?;
    Ok(status_code(status))
}

fn status_code(status: ExitStatus) -> i32 {
    status
        .code()
        .unwrap_or_else(|| 128 + status.signal().unwrap_or(1))
}

fn retire_watcher_hooks(agent: &str) -> io::Result<()> {
    let (variable, directory, file) = match agent {
        "codex" => ("CODEX_HOME", ".codex", "hooks.json"),
        "claude" => ("CLAUDE_CONFIG_DIR", ".claude", "settings.json"),
        _ => return Ok(()),
    };
    let path = env::var_os(variable)
        .map(PathBuf::from)
        .unwrap_or(home()?.join(directory))
        .join(file);
    hooks::remove_watcher_hooks(&path)
}

fn launch(options: Options, agent: &OsStr, args: &[OsString], data: &Path) -> io::Result<i32> {
    let harness = Path::new(agent)
        .file_name()
        .and_then(OsStr::to_str)
        .ok_or_else(|| bad("invalid agent executable"))?;
    if options.dry_run {
        eprintln!(
            "DevSK would launch {} with {} unchanged argument(s).",
            agent.to_string_lossy(),
            args.len()
        );
        return Ok(0);
    }
    // Agent administration commands still work independently of the skills cache.
    if args
        .iter()
        .any(|arg| arg == "--version" || arg == "--help" || arg == "-h")
        || args.first().is_some_and(|arg| {
            [
                "help",
                "login",
                "logout",
                "completion",
                "mcp",
                "plugin",
                "doctor",
                "features",
                "update",
            ]
            .iter()
            .any(|command| arg == *command)
        })
    {
        return Ok(status_code(Command::new(agent).args(args).status()?));
    }

    let config = configuration(data)?;
    let source = configured(options.source.clone(), "DEVSK_SKILL_DIR", &Value::Null)
        .or_else(|| {
            env::var("DEVSK_REPO")
                .ok()
                .filter(|value| !value.is_empty())
        })
        .or_else(|| {
            config["skill_source"]
                .as_str()
                .filter(|value| !value.is_empty())
                .map(str::to_owned)
        })
        .unwrap_or_else(|| DEFAULT_SOURCE.to_owned());
    let catalog = Catalog::load(catalog::resolve(
        &source,
        &data.join("sources"),
        options.offline,
    )?)?;
    let mut model_problem = None;
    let model = if options.no_monitor {
        None
    } else {
        watcher_model(&options, &config).unwrap_or_else(|error| {
            eprintln!("DevSK watcher: {error}. Using local checks.");
            model_problem = Some(error.to_string());
            None
        })
    };
    let sessions = data.join("sessions");
    fs::create_dir_all(&sessions)?;
    let session = tempfile::Builder::new()
        .prefix("session-")
        .tempdir_in(sessions)?;
    fs::write(session.path().join("agent"), harness)?;
    let context = session.path().join("context");
    fs::write(&context, &catalog.context)?;
    if let Err(error) = retire_watcher_hooks(harness) {
        eprintln!("DevSK could not remove its previous {harness} watcher hooks: {error}");
    }
    let menu = config["show_top_left_menu"] != false;
    let headless = (harness == "codex"
        && args
            .first()
            .is_some_and(|argument| argument == "exec" || argument == "e"))
        || (harness == "claude"
            && args
                .iter()
                .any(|argument| argument == "--print" || argument == "-p"));
    let terminal = if !options.no_monitor
        && !headless
        && io::stdin().is_terminal()
        && io::stdout().is_terminal()
        && io::stderr().is_terminal()
        && env::var_os("TERM").is_some_and(|term| term != "dumb" && !term.is_empty())
    {
        match terminal::Terminal::open(menu) {
            Ok(terminal) => Some(terminal),
            Err(error) => {
                eprintln!("DevSK watcher panel unavailable: {error}");
                None
            }
        }
    } else {
        None
    };
    let status = if options.no_monitor {
        "Watcher disabled"
    } else if model.is_some() {
        "Watching activity (model first)"
    } else {
        "Watching activity (local checks)"
    };
    fs::write(session.path().join("status"), status)?;
    if !options.no_monitor {
        watch::activity(session.path(), &format!("Main agent: {harness}"));
        watch::activity(session.path(), "Observing the wrapped agent from launch");
        if let Some(model) = &model {
            watch::activity(session.path(), &format!("Model configured: {}", model.name));
        } else if let Some(problem) = model_problem {
            watch::activity(
                session.path(),
                &format!("Model configuration: {problem}. Using local checks."),
            );
        } else {
            watch::activity(
                session.path(),
                "No model configured. Local checks are available. See devsk --config.",
            );
        }
        watch::activity(session.path(), status);
    }

    let stopped = Arc::new(AtomicBool::new(false));
    let interrupted = Arc::new(AtomicBool::new(false));
    for signal in [libc::SIGTERM, libc::SIGHUP] {
        signal_hook::flag::register(signal, stopped.clone())?;
    }
    // Track external interrupts. The terminal sends keyboard Ctrl-C to the agent.
    signal_hook::flag::register(libc::SIGINT, interrupted.clone())?;
    let mut command = Command::new(agent);
    command
        .args(args)
        .env_remove("DEVSK_SESSION_DIR")
        .env("DEVSK_CONTEXT_PATH", &context)
        .env("DEVSK_AGENT", harness)
        .env("DEVSK_SKILL_DIR", &catalog.root)
        .env("DEVSK_SKILLS_PATH", &catalog.root)
        .env_remove("DEVSK_API_KEY")
        .stdin(Stdio::inherit())
        .stdout(Stdio::inherit())
        .stderr(Stdio::inherit());
    let observation = Arc::new(watch::Observation::new(
        model.as_ref().is_some_and(|model| model.share_transcript),
    ));
    if !options.no_monitor && terminal.is_none() {
        command.stdout(Stdio::piped()).stderr(Stdio::piped());
    }
    let mut child = match &terminal {
        Some(terminal) => terminal.spawn(&mut command)?,
        None => command.spawn()?,
    };
    drop(command);
    if let Err(error) = fs::write(session.path().join("pid"), child.id().to_string()) {
        let _ = child.kill();
        let _ = child.wait();
        return Err(error);
    }
    let stdout_relay = child.stdout.take().map(|stream| {
        let path = session.path().to_owned();
        let observation = observation.clone();
        thread::spawn(move || watch::relay(stream, io::stdout(), &observation, &path))
    });
    let stderr_relay = child.stderr.take().map(|stream| {
        let path = session.path().to_owned();
        let observation = observation.clone();
        thread::spawn(move || watch::relay(stream, io::stderr(), &observation, &path))
    });
    let worker = if options.no_monitor {
        None
    } else {
        let path = session.path().to_path_buf();
        let flag = stopped.clone();
        let has_panel = terminal.is_some();
        let observation = observation.clone();
        Some(thread::spawn(move || {
            watch::run(
                &path,
                &catalog,
                model.as_ref(),
                &flag,
                has_panel,
                &observation,
            )
        }))
    };
    let result = if let Some(terminal) = terminal {
        terminal.run(
            &mut child,
            session.path(),
            &stopped,
            &interrupted,
            menu,
            &observation,
        )
    } else {
        wait_for_agent(&mut child, session.path(), &stopped, &interrupted)
    };
    stopped.store(true, Ordering::Relaxed);
    let _ = child.kill();
    let _ = child.wait();
    if matches!(result, Ok(code) if code != 143) {
        for relay in [stdout_relay, stderr_relay].into_iter().flatten() {
            relay
                .join()
                .map_err(|_| io::Error::other("agent output relay failed"))??;
        }
    }
    if let Some(worker) = worker {
        let _ = worker.join();
    }
    result
}

fn wait_for_agent(
    child: &mut std::process::Child,
    dir: &Path,
    stopped: &AtomicBool,
    interrupted: &AtomicBool,
) -> io::Result<i32> {
    loop {
        if let Some(status) = child.try_wait()? {
            return Ok(status_code(status));
        }
        if stopped.load(Ordering::Relaxed) || dir.join("stop").exists() {
            return Ok(143);
        }
        if interrupted.swap(false, Ordering::Relaxed) && !io::stdin().is_terminal() {
            // SAFETY: this is a live child process owned by this supervisor.
            unsafe { libc::kill(child.id() as libc::pid_t, libc::SIGINT) };
        }
        thread::sleep(Duration::from_millis(60));
    }
}

fn container(data: &Path, action: &str, agent: Option<&OsStr>) -> io::Result<i32> {
    if !matches!(action, "stop" | "status") {
        return Err(bad("use container start, stop, or status"));
    }
    let mut found = false;
    for entry in fs::read_dir(data.join("sessions"))
        .into_iter()
        .flatten()
        .flatten()
    {
        let path = entry.path();
        let (Ok(harness), Ok(pid)) = (
            fs::read_to_string(path.join("agent")),
            fs::read_to_string(path.join("pid")),
        ) else {
            continue;
        };
        if agent.is_some_and(|name| name != harness.as_str()) {
            continue;
        }
        // SAFETY: signal zero queries process existence without delivering a signal.
        if !pid
            .parse::<libc::pid_t>()
            .is_ok_and(|pid| pid > 0 && unsafe { libc::kill(pid, 0) == 0 })
        {
            continue;
        }
        found = true;
        if action == "stop" {
            fs::write(path.join("stop"), "")?;
        }
        let status = if watch::paused(&path) {
            "Watcher paused".to_owned()
        } else {
            fs::read_to_string(path.join("status")).unwrap_or_default()
        };
        println!(
            "{harness} PID {pid}: {}",
            if action == "stop" {
                "stop requested"
            } else {
                status.trim()
            }
        );
    }
    if !found {
        println!("No active DevSK sessions.");
    }
    Ok(0)
}

fn skills(data: &Path, options: &Options, args: &[OsString]) -> io::Result<i32> {
    let config = configuration(data)?;
    let source = configured(
        options.source.clone(),
        "DEVSK_SKILL_DIR",
        &config["skill_source"],
    )
    .or_else(|| env::var("DEVSK_REPO").ok())
    .unwrap_or_else(|| root().to_string_lossy().into_owned());
    let catalog = Catalog::load(catalog::resolve(
        &source,
        &data.join("sources"),
        options.offline,
    )?)?;
    match args.first().and_then(|arg| arg.to_str()) {
        None => {
            for (name, skill) in catalog.skills {
                println!("{name}: {}", skill.trigger);
            }
        }
        Some("suggest") => {
            let query = args[1..]
                .iter()
                .map(|arg| arg.to_string_lossy())
                .collect::<Vec<_>>()
                .join(" ")
                .to_ascii_lowercase();
            for (name, skill) in catalog.skills {
                let matches = skill
                    .trigger
                    .split(|ch: char| !ch.is_alphanumeric())
                    .any(|word| word.len() >= 4 && query.contains(&word.to_ascii_lowercase()));
                if skill.always || matches {
                    println!("{name}: {}", skill.path.display());
                }
            }
        }
        Some(name) => {
            let skill = catalog
                .skills
                .get(name)
                .ok_or_else(|| bad("skill not found"))?;
            print!("{}", fs::read_to_string(&skill.path)?);
        }
    }
    Ok(0)
}

fn main_result() -> io::Result<i32> {
    let all = env::args_os().skip(1).collect::<Vec<_>>();
    let (options, arguments) = parse(&all)?;
    let Some((subcommand, arguments)) = arguments.split_first() else {
        println!("{HELP}");
        return Ok(0);
    };
    let data = app_data()?;
    match subcommand.to_str() {
        Some("__devsk_supervisor_hook") => Ok(0),
        Some("--help" | "-h" | "help") => {
            println!("{HELP}");
            Ok(0)
        }
        Some("--version") => {
            println!("devsk {}", env!("CARGO_PKG_VERSION"));
            Ok(0)
        }
        Some("--config" | "-c" | "config") => delegate(
            "python3",
            "scripts/devsk-provider/interactive_config.py",
            arguments,
        ),
        Some("provider") => delegate(
            "python3",
            "scripts/devsk-provider/provider-cli.py",
            arguments,
        ),
        Some("watcher") if arguments == ["check"] => {
            let config = configuration(&data)?;
            let model = watcher_model(&options, &config)?
                .ok_or_else(|| bad("configure a watcher model and API key in devsk --config"))?;
            let endpoint: ureq::http::Uri = model
                .base
                .parse()
                .map_err(|_| bad("invalid watcher API URL"))?;
            println!(
                "Checking {} at {}",
                model.name,
                endpoint.host().unwrap_or_default()
            );
            model.check().map_err(io::Error::other)?;
            println!("Watcher model replied successfully.");
            Ok(0)
        }
        Some("mcp") => delegate("python3", "scripts/mcp_watcher.py", arguments),
        Some("verify" | "pre-push") => delegate("python3", "scripts/verify.py", arguments),
        Some("block-push") => delegate("python3", "scripts/block_push.py", arguments),
        Some("scan") => delegate("python3", "human-writing/scripts/scan.py", arguments),
        Some("init") => {
            let mut args = vec![subcommand.clone()];
            args.extend_from_slice(arguments);
            if let Some(source) = options.source {
                args.extend(["--repo".into(), source.into()]);
            }
            if options.dry_run {
                args.push("--dry-run".into());
            }
            let result = delegate("bash", "scripts/workspace-commands.sh", &args)?;
            if result == 0 && !args.iter().any(|arg| arg == "--dry-run") {
                for agent in ["codex", "claude"] {
                    if let Err(error) = retire_watcher_hooks(agent) {
                        eprintln!(
                            "DevSK could not remove its previous {agent} watcher hooks: {error}"
                        );
                    }
                }
            }
            Ok(result)
        }
        Some("skills" | "skill") => skills(&data, &options, arguments),
        Some("fetch" | "update" | "seed" | "timer") => {
            let mut args = vec![subcommand.clone()];
            args.extend_from_slice(arguments);
            if let Some(source) = options.source {
                args.extend(["--repo".into(), source.into()]);
            }
            if options.dry_run {
                args.push("--dry-run".into());
            }
            delegate("bash", "scripts/workspace-commands.sh", &args)
        }
        Some("run") => {
            let (agent, args) = arguments
                .split_first()
                .ok_or_else(|| bad("run expects an agent executable"))?;
            launch(options, agent, args, &data)
        }
        Some("container") => {
            let (action, args) = arguments
                .split_first()
                .ok_or_else(|| bad("container expects an action"))?;
            if action == "start" {
                let (agent, args) = args
                    .split_first()
                    .ok_or_else(|| bad("container start expects an agent"))?;
                launch(options, agent, args, &data)
            } else {
                container(
                    &data,
                    action.to_str().unwrap_or_default(),
                    args.first().map(OsString::as_os_str),
                )
            }
        }
        Some("codex" | "claude" | "opencode" | "aider" | "kilo" | "pi") => {
            launch(options, subcommand, arguments, &data)
        }
        _ => Err(bad(
            "unknown command. Use devsk run for another agent executable",
        )),
    }
}

fn main() -> ExitCode {
    match main_result() {
        Ok(code) => ExitCode::from(code as u8),
        Err(error) => {
            eprintln!("DevSK: {error}");
            ExitCode::FAILURE
        }
    }
}
