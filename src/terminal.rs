use crate::panes::{recent_activity, Layout, TerminalReplies};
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

struct AlternateScreen;

impl Drop for AlternateScreen {
    fn drop(&mut self) {
        let mut output = io::stdout().lock();
        let _ = output.write_all(b"\x1b[?2026l\x1b[0m\x1b[?25h\x1b[?1l\x1b[?2004l\x1b[?1000l\x1b[?1002l\x1b[?1003l\x1b[?1005l\x1b[?1006l\x1b[?1015l\x1b>\x1b[0 q\x1b[?1049l");
        let _ = output.flush();
    }
}

impl Drop for RawMode {
    fn drop(&mut self) {
        // SAFETY: this termios was saved from stdin before setting raw mode.
        unsafe { libc::tcsetattr(STDIN, libc::TCSANOW, &self.0) };
    }
}

impl Terminal {
    pub fn open(menu: bool) -> io::Result<Self> {
        let size = window_size()?;
        let agent_size = Layout::new(size, menu).agent_size(size);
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
                &agent_size,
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
        let _alternate = AlternateScreen;
        let stdout = io::stdout();
        let mut output = stdout.lock();
        output.write_all(b"\x1b[?1049h")?;
        let mut layout = Layout::new(size, menu);
        let mut agent = vt100::Parser::new_with_callbacks(
            layout.agent_rows,
            layout.agent_cols,
            0,
            TerminalReplies::default(),
        );
        let mut modes = String::new();
        let mut keys = Keys::default();
        let mut pending = Vec::new();
        let mut flush_keys_at = Instant::now();
        let mut last_render = Instant::now() - Duration::from_secs(1);
        let mut last_frame = String::new();
        let mut last_activity = String::new();
        let mut agent_changed = true;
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
                    layout = Layout::new(updated, menu);
                    agent.set_size(layout.agent_rows, layout.agent_cols);
                    let agent_size = layout.agent_size(updated);
                    // SAFETY: agent_size points to a valid winsize and master is open.
                    unsafe {
                        check(libc::ioctl(
                            master.as_raw_fd(),
                            libc::TIOCSWINSZ,
                            &agent_size,
                        ))?
                    };
                    size = updated;
                    last_frame.clear();
                    agent_changed = true;
                }
            }

            let mut read_output = false;
            if fds[0].revents & (libc::POLLIN | libc::POLLHUP) != 0 {
                match master.read(&mut buffer) {
                    Ok(count) if count > 0 => {
                        agent.process(&buffer[..count]);
                        pending.append(&mut agent.callbacks_mut().0);
                        read_output = true;
                        agent_changed = true;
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
                drop(output);
                drop(_alternate);
                drop(_restore);
                let final_text = agent.screen().contents();
                if !final_text.trim().is_empty() && !agent.screen().alternate_screen() {
                    writeln!(io::stdout(), "{}", final_text.trim_end())?;
                }
                return Ok(status_code(status));
            }

            if fds[1].revents & libc::POLLIN != 0 {
                // SAFETY: buffer can hold up to buffer.len() bytes from stdin.
                let count = unsafe { libc::read(STDIN, buffer.as_mut_ptr().cast(), buffer.len()) };
                if count > 0 {
                    for action in keys.feed(&buffer[..count as usize], &mut pending) {
                        match action {
                            Action::Start => {
                                fs::write(dir.join("monitor-started"), "")?;
                                match fs::remove_file(dir.join("monitor-paused")) {
                                    Ok(()) => watch::set_status(dir, "Watching agent activity"),
                                    Err(error) if error.kind() == io::ErrorKind::NotFound => {
                                        watch::activity(dir, "Watcher started manually")
                                    }
                                    Err(error) => return Err(error),
                                }
                            }
                            Action::Pause => {
                                fs::write(dir.join("monitor-paused"), "")?;
                                watch::activity(dir, "Watcher paused manually");
                            }
                            Action::Submit
                                if watch::waiting(dir) && !dir.join("input-submitted").exists() =>
                            {
                                fs::write(dir.join("input-submitted"), "")?;
                                watch::activity(
                                    dir,
                                    "Input sent to agent. Awaiting prompt or tool hook",
                                );
                            }
                            Action::Submit => {}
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

            if last_render.elapsed() >= Duration::from_millis(35) {
                let next_modes = agent.screen().input_mode_formatted();
                if modes != next_modes {
                    // Forward input modes only. Cursor movement and drawing stay in the pane.
                    output.write_all(
                        b"\x1b[?1000l\x1b[?1002l\x1b[?1003l\x1b[?1005l\x1b[?1006l\x1b[?1015l",
                    )?;
                    output.write_all(next_modes.as_bytes())?;
                    modes = next_modes;
                }
                let log = recent_activity(dir).unwrap_or_default();
                if agent_changed || last_activity != log {
                    let next = layout.draw(agent.screen(), dir, &log);
                    if last_frame != next {
                        output.write_all(next.as_bytes())?;
                        last_frame = next;
                    }
                    last_activity = log;
                    agent_changed = false;
                }
                output.flush()?;
                last_render = Instant::now();
            }
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
enum Action {
    Start,
    Pause,
    Submit,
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
                if !self.pasting && matches!(self.prefix.as_slice(), b"\r" | b"\n") {
                    actions.push(Action::Submit);
                }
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
