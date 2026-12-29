use crate::watch;
use std::fmt::Write as _;
use std::fs::File;
use std::io::{self, Read, Seek, SeekFrom};
use std::num::NonZeroU16;
use std::path::Path;

pub struct Layout {
    pub agent_rows: NonZeroU16,
    pub agent_cols: NonZeroU16,
    top: u16,
    watcher_row: u16,
    watcher_col: u16,
    watcher_rows: u16,
    watcher_cols: u16,
}

impl Layout {
    pub fn new(size: libc::winsize, menu: bool) -> Self {
        let rows = size.ws_row.max(2);
        let cols = size.ws_col.max(2);
        let top = u16::from(menu && rows >= 5);
        let (agent_rows, agent_cols, watcher_row, watcher_col, watcher_rows, watcher_cols) =
            if cols >= 76 {
                let width = (cols / 3).clamp(30, 52);
                (
                    rows - top,
                    cols - width - 1,
                    1,
                    cols - width + 1,
                    rows,
                    width,
                )
            } else {
                let height = (rows / 3).max(1);
                (
                    rows - top - height,
                    cols,
                    rows - height + 1,
                    1,
                    height,
                    cols,
                )
            };
        Self {
            agent_rows: NonZeroU16::new(agent_rows).unwrap(),
            agent_cols: NonZeroU16::new(agent_cols).unwrap(),
            top,
            watcher_row,
            watcher_col,
            watcher_rows,
            watcher_cols,
        }
    }

    pub fn agent_size(&self, mut size: libc::winsize) -> libc::winsize {
        size.ws_xpixel = (u32::from(size.ws_xpixel) * u32::from(self.agent_cols.get())
            / u32::from(size.ws_col.max(1))) as u16;
        size.ws_ypixel = (u32::from(size.ws_ypixel) * u32::from(self.agent_rows.get())
            / u32::from(size.ws_row.max(1))) as u16;
        size.ws_row = self.agent_rows.get();
        size.ws_col = self.agent_cols.get();
        size
    }

    pub fn draw(&self, agent: &vt100::Screen, dir: &Path, log: &str) -> String {
        let mut frame = String::from("\x1b[?2026h\x1b[?25l\x1b[0m\x1b[H\x1b[2J");
        if self.top != 0 {
            let menu = "DevSK controls   F7 Start / Resume   F8 Pause";
            let label = &menu[..menu.len().min(usize::from(self.agent_cols.get() - 1))];
            let _ = write!(frame, "\x1b[1;1H\x1b[1;36m{label}\x1b[0m");
        }
        for (index, line) in agent.rows_formatted(0, self.agent_cols.get()).enumerate() {
            let _ = write!(
                frame,
                "\x1b[{};1H\x1b[0m{line}",
                index + 1 + usize::from(self.top)
            );
        }
        frame.push_str("\x1b[0m");
        if self.watcher_col > 1 {
            for row in 1..=self.watcher_rows {
                let _ = write!(frame, "\x1b[{row};{}H\x1b[2m│\x1b[0m", self.watcher_col - 1);
            }
        }
        let header = if watch::paused(dir) {
            "Paused (F7 to resume)"
        } else if watch::waiting(dir) {
            if dir.join("input-submitted").exists() {
                "Input sent. Awaiting hook"
            } else {
                "Waiting for the first prompt"
            }
        } else if !dir.join("hook-connected").exists() {
            "Running. Awaiting hooks"
        } else {
            "Running"
        };
        // Reserve a column at the physical edge to avoid terminal autowrap.
        let width = usize::from(self.watcher_cols - 1).max(1);
        let title = format!("DevSK watcher | {header}");
        let (label, state) = if title.len() > width {
            ("DevSK watcher", Some(header))
        } else {
            (&*title, None)
        };
        let label: String = label.chars().take(width).collect();
        let _ = write!(
            frame,
            "\x1b[{};{}H\x1b[0;1;30;46m{label:<width$}\x1b[0m",
            self.watcher_row, self.watcher_col
        );
        let mut lines = Vec::new();
        for entry in log.lines() {
            let entry: String = entry
                .chars()
                .filter(|character| !character.is_control())
                .map(|character| if character.is_ascii() { character } else { '?' })
                .collect();
            let mut remaining = entry.as_str();
            while remaining.len() > width {
                let split = remaining[..width]
                    .rfind(' ')
                    .filter(|pos| *pos > 0)
                    .unwrap_or(width);
                lines.push(remaining[..split].to_owned());
                remaining = remaining[split..].trim_start();
            }
            lines.push(remaining.to_owned());
        }
        let mut row = self.watcher_row + 1;
        if let Some(state) = state.filter(|_| self.watcher_rows > 1) {
            let state: String = state.chars().take(width).collect();
            let _ = write!(
                frame,
                "\x1b[{row};{}H\x1b[1m{state}\x1b[0m",
                self.watcher_col
            );
            row += 1;
        }
        let available = usize::from(self.watcher_row + self.watcher_rows - row);
        let skip = lines.len().saturating_sub(available);
        for line in lines.into_iter().skip(skip) {
            let _ = write!(frame, "\x1b[{row};{}H{line}", self.watcher_col);
            row += 1;
        }
        let (row, col) = agent.cursor_position();
        let row = row.min(self.agent_rows.get() - 1) + self.top + 1;
        let col = col.min(self.agent_cols.get() - 1) + 1;
        let _ = write!(frame, "\x1b[{row};{col}H");
        if !agent.hide_cursor() {
            frame.push_str("\x1b[?25h");
        }
        frame.push_str("\x1b[?2026l");
        frame
    }
}

pub fn recent_activity(dir: &Path) -> io::Result<String> {
    let mut log = File::open(dir.join("activity"))?;
    let offset = log.metadata()?.len().saturating_sub(12 * 1024);
    log.seek(SeekFrom::Start(offset))?;
    let mut bytes = Vec::new();
    log.take(12 * 1024).read_to_end(&mut bytes)?;
    let text = String::from_utf8_lossy(&bytes);
    let text = if offset == 0 {
        &text
    } else {
        text.split_once('\n').map_or("", |(_, lines)| lines)
    };
    Ok(text.to_owned())
}

#[derive(Default)]
pub struct TerminalReplies(pub Vec<u8>);

impl vt100::Callbacks for TerminalReplies {
    fn unhandled_csi(
        &mut self,
        screen: &mut vt100::Screen,
        first: Option<u8>,
        _: Option<u8>,
        params: &[&[u16]],
        command: char,
    ) {
        use std::io::Write;
        let parameter = params.first().and_then(|value| value.first()).copied();
        match (first, command, parameter) {
            (None, 'n', Some(6)) => {
                let (row, col) = screen.cursor_position();
                let _ = write!(self.0, "\x1b[{};{}R", row + 1, col + 1);
            }
            (None, 'n', Some(5)) => self.0.extend_from_slice(b"\x1b[0n"),
            (None, 'c', None | Some(0)) => self.0.extend_from_slice(b"\x1b[?1;2c"),
            (None, 't', Some(18)) => {
                let (rows, cols) = screen.size();
                let _ = write!(self.0, "\x1b[8;{rows};{cols}t");
            }
            _ => {}
        }
    }
}
