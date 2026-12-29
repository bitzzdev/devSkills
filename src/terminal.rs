use crate::{status_code, watch};
use std::fs::{self, File};
use std::io::{self, Read, Write};
use std::mem::MaybeUninit;
use std::os::fd::{AsRawFd, FromRawFd};
use std::os::unix::process::CommandExt;
use std::path::Path;
use std::process::{Child, Command, Stdio};
use std::sync::atomic::{AtomicBool, Ordering};
use std::time::{Duration, Instant};

const START: &[u8] = b"\x1b[18~";
const PAUSE: &[u8] = b"\x1b[19~";
const PASTE_START: &[u8] = b"\x1b[200~";
const PASTE_END: &[u8] = b"\x1b[201~";
const STDIN: libc::c_int = libc::STDIN_FILENO;
const STDOUT: libc::c_int = libc::STDOUT_FILENO;

pub struct Terminal {
    master: File,
    slave: File,
    original: libc::termios,
    size: libc::winsize,
}

fn check(result: libc::c_int) -> io::Result<()> {
    if result < 0 {
        Err(io::Error::last_os_error())
    } else {
        Ok(())
    }
}

fn window_size() -> io::Result<libc::winsize> {
    let mut size = MaybeUninit::uninit();
    // SAFETY: ioctl initializes a winsize at the supplied pointer on success.
    unsafe {
        check(libc::ioctl(STDOUT, libc::TIOCGWINSZ, size.as_mut_ptr()))?;
        Ok(size.assume_init())
    }
}

struct RawMode(libc::termios);

impl Drop for RawMode {
    fn drop(&mut self) {
        // SAFETY: this termios was saved from stdin before setting raw mode.
        unsafe { libc::tcsetattr(STDIN, libc::TCSANOW, &self.0) };
    }
}

impl Terminal {
    pub fn open() -> io::Result<Self> {
        let size = window_size()?;
        let mut original = MaybeUninit::uninit();
        let mut master = -1;
        let mut slave = -1;
        // SAFETY: tcgetattr initializes termios; openpty returns two owned descriptors.
        let (master, slave, original) = unsafe {
            check(libc::tcgetattr(STDIN, original.as_mut_ptr()))?;
            let original = original.assume_init();
            check(libc::openpty(
                &mut master,
                &mut slave,
                std::ptr::null_mut(),
                &original,
                &size,
            ))?;
            (
                File::from_raw_fd(master),
                File::from_raw_fd(slave),
                original,
            )
        };
        for fd in [master.as_raw_fd(), slave.as_raw_fd()] {
            // SAFETY: both descriptors are open and owned by this terminal.
            unsafe { check(libc::fcntl(fd, libc::F_SETFD, libc::FD_CLOEXEC))? };
        }
        // SAFETY: the master is a new descriptor with no other callers.
        unsafe {
            check(libc::fcntl(
                master.as_raw_fd(),
                libc::F_SETFL,
                libc::O_NONBLOCK,
            ))?
        };
        Ok(Self {
            master,
            slave,
            original,
            size,
        })
    }

    pub fn spawn(&self, command: &mut Command) -> io::Result<Child> {
        command
            .stdin(Stdio::from(self.slave.try_clone()?))
            .stdout(Stdio::from(self.slave.try_clone()?))
            .stderr(Stdio::from(self.slave.try_clone()?));
        // SAFETY: only async-signal-safe OS calls are used between fork and exec.
        unsafe {
            command.pre_exec(|| {
                check(libc::setsid())?;
                check(libc::ioctl(STDIN, libc::TIOCSCTTY, 0))
            });
        }
        command.spawn()
    }

    pub fn run(
        self,
        child: &mut Child,
        dir: &Path,
        stopped: &AtomicBool,
        interrupted: &AtomicBool,
        menu: bool,
    ) -> io::Result<i32> {
        let Self {
            mut master,
            slave,
            original,
            mut size,
        } = self;
        drop(slave);
        let mut raw = original;
        // SAFETY: raw is an initialized termios for stdin's terminal.
        unsafe {
            libc::cfmakeraw(&mut raw);
            check(libc::tcsetattr(STDIN, libc::TCSANOW, &raw))?;
        }
        let _restore = RawMode(original);
        let stdout = io::stdout();
        let mut output = stdout.lock();
        let mut keys = Keys::default();
        let mut pending = Vec::new();
        let mut flush_keys_at = Instant::now();
        let mut panel = panel_text(dir, menu, size);
        output.write_all(panel.as_bytes())?;
        output.flush()?;
        let mut last_output = Instant::now();
        let mut dirty = false;
        let mut buffer = [0; 8192];

        loop {
            if stopped.load(Ordering::Relaxed) || dir.join("stop").exists() {
                return Ok(143);
            }
            if interrupted.swap(false, Ordering::Relaxed) {
                // SAFETY: the PID belongs to the child started by this wrapper.
                unsafe { libc::kill(child.id() as libc::pid_t, libc::SIGINT) };
            }
            let mut fds = [
                libc::pollfd {
                    fd: master.as_raw_fd(),
                    events: libc::POLLIN,
                    revents: 0,
                },
                libc::pollfd {
                    fd: STDIN,
                    events: 0,
                    revents: 0,
                },
            ];
            if pending.is_empty() {
                fds[1].events = libc::POLLIN;
            } else {
                fds[0].events |= libc::POLLOUT;
            }
            // SAFETY: fds is valid for the duration of the poll call.
            if unsafe { libc::poll(fds.as_mut_ptr(), 2, 35) } < 0 {
                let error = io::Error::last_os_error();
                if error.kind() == io::ErrorKind::Interrupted {
                    continue;
                }
                return Err(error);
            }

            if let Ok(updated) = window_size() {
                if (size.ws_col, size.ws_row, size.ws_xpixel, size.ws_ypixel)
                    != (
                        updated.ws_col,
                        updated.ws_row,
                        updated.ws_xpixel,
                        updated.ws_ypixel,
                    )
                {
                    // SAFETY: updated points to a valid winsize and master is open.
                    unsafe { check(libc::ioctl(master.as_raw_fd(), libc::TIOCSWINSZ, &updated))? };
                    size = updated;
                    dirty = true;
                }
            }

            let mut read_output = false;
            if fds[0].revents & (libc::POLLIN | libc::POLLHUP) != 0 {
                match master.read(&mut buffer) {
                    Ok(count) if count > 0 => {
                        output.write_all(&buffer[..count])?;
                        output.flush()?;
                        read_output = true;
                        dirty = true;
                        last_output = Instant::now();
                    }
                    Ok(_) => {}
                    Err(error)
                        if error.kind() == io::ErrorKind::WouldBlock
                            || error.raw_os_error() == Some(libc::EIO) => {}
                    Err(error) => return Err(error),
                }
            }

            if let Some(status) = child.try_wait()? {
                if read_output {
                    continue;
                }
                return Ok(status_code(status));
            }

            if fds[1].revents & libc::POLLIN != 0 {
                // SAFETY: buffer can hold up to buffer.len() bytes from stdin.
                let count = unsafe { libc::read(STDIN, buffer.as_mut_ptr().cast(), buffer.len()) };
                if count > 0 {
                    for action in keys.feed(&buffer[..count as usize], &mut pending) {
                        if action == Action::Start {
                            fs::write(dir.join("monitor-started"), "")?;
                            match fs::remove_file(dir.join("monitor-paused")) {
                                Ok(()) => watch::set_status(dir, "Watching agent activity"),
                                Err(error) if error.kind() == io::ErrorKind::NotFound => {}
                                Err(error) => return Err(error),
                            }
                        } else {
                            fs::write(dir.join("monitor-paused"), "")?;
                        }
                    }
                    flush_keys_at = Instant::now() + Duration::from_millis(75);
                }
            }
            if Instant::now() >= flush_keys_at {
                pending.append(&mut keys.prefix);
            }
            if !pending.is_empty() {
                match master.write(&pending) {
                    Ok(count) => {
                        pending.drain(..count);
                    }
                    Err(error)
                        if error.kind() == io::ErrorKind::WouldBlock
                            || error.kind() == io::ErrorKind::Interrupted
                            || error.raw_os_error() == Some(libc::EIO) => {}
                    Err(error) => return Err(error),
                }
            }

            if last_output.elapsed() >= Duration::from_millis(35) {
                let next = panel_text(dir, menu, size);
                if dirty || panel != next {
                    output.write_all(next.as_bytes())?;
                    output.flush()?;
                    panel = next;
                    dirty = false;
                }
            }
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
enum Action {
    Start,
    Pause,
}

#[derive(Default)]
struct Keys {
    prefix: Vec<u8>,
    pasting: bool,
}

impl Keys {
    fn feed(&mut self, input: &[u8], passthrough: &mut Vec<u8>) -> Vec<Action> {
        let mut actions = Vec::new();
        for &byte in input {
            self.prefix.push(byte);
            let paste_marker = if self.pasting { PASTE_END } else { PASTE_START };
            if self.prefix == paste_marker {
                self.pasting = !self.pasting;
                passthrough.append(&mut self.prefix);
            } else if !self.pasting && self.prefix == START {
                actions.push(Action::Start);
                self.prefix.clear();
            } else if !self.pasting && self.prefix == PAUSE {
                actions.push(Action::Pause);
                self.prefix.clear();
            } else if !(paste_marker.starts_with(&self.prefix)
                || !self.pasting
                    && (START.starts_with(&self.prefix) || PAUSE.starts_with(&self.prefix)))
            {
                if byte == 0x1b && self.prefix.len() > 1 {
                    self.prefix.pop();
                    passthrough.append(&mut self.prefix);
                    self.prefix.push(byte);
                } else {
                    passthrough.append(&mut self.prefix);
                }
            }
        }
        actions
    }
}

fn panel_text(dir: &Path, menu: bool, size: libc::winsize) -> String {
    let columns = usize::from(size.ws_col);
    if columns < 32 || size.ws_row < 5 {
        return String::new();
    }
    let menu_width = if menu && columns >= 56 { 24 } else { 0 };
    let width = (columns - menu_width - 2).min(54);
    let start = columns - width;
    let message = if watch::paused(dir) {
        "Paused (F7 to resume)".to_owned()
    } else if watch::waiting(dir) {
        "Waiting for the first prompt".to_owned()
    } else {
        fs::read_to_string(dir.join("status")).unwrap_or_default()
    };
    let line = message
        .chars()
        .filter(|ch| ch.is_ascii() && !ch.is_ascii_control())
        .take(width)
        .collect::<String>();
    let mut panel = format!(
        "\x1b7\x1b[1;{start}H\x1b[0;1;30;46m{:<width$}\x1b[2;{start}H\x1b[0;30;47m{line:<width$}",
        " DevSK watcher",
    );
    if menu_width != 0 {
        panel.push_str("\x1b[1;1H\x1b[0;1;30;46m DevSK controls         \x1b[2;1H\x1b[0;30;47m F7 Start    F8 Pause   ");
    }
    panel.push_str("\x1b8");
    panel
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn intercepts_split_shortcuts_and_passes_through_paste_and_other_keys() {
        let mut keys = Keys::default();
        let mut forwarded = Vec::new();
        assert!(keys.feed(b"text\x1b[1", &mut forwarded).is_empty());
        assert_eq!(
            keys.feed(b"8~\x1b[19~\x1b[A", &mut forwarded),
            [Action::Start, Action::Pause]
        );
        assert!(keys
            .feed(b"\x1b[200~\x1b[18~\x1b[201~", &mut forwarded)
            .is_empty());
        assert_eq!(forwarded, b"text\x1b[A\x1b[200~\x1b[18~\x1b[201~");
    }
}
