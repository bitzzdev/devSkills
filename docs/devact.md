# devact

`devact` is a file and web tool for agents. It is one file, `scripts/devAct.mjs`, and needs only Node.js 24. It does not use `git` or `patch`.

## Install

`./install.sh` copies it to `$CODEX_HOME/scripts/` and writes a `devact` launcher to `~/.local/bin` (set `DEVACT_BIN_DIR` to change this). On Git Bash for Windows it also writes `devact.cmd`. It can run without installing: `node scripts/devAct.mjs <command>`.

## Commands

| Command | Action |
| --- | --- |
| `patch [file \| text]` | Apply a unified diff. Reads stdin when no argument is given. |
| `read <file>[:from-to]...` | Print files or line ranges. |
| `new <path>...` | Create empty files. A path ending in `/` is a folder. |
| `rm <path>...` | Delete files and folders, including folder contents. |
| `move <from> <to>` | Move or rename. An existing destination is never overwritten. |
| `copy <from> <to>` | Copy a file or folder. |
| `search <regex> [path...]` | Matching lines as `file:line:text`. |
| `find <glob> [path...]` | Files by name. `**/` spans folders. |
| `info <path>...` | Size, lines and SHA-256. |
| `web <url>...` | Page content as text with headings, lists and links. |
| `scrape <url>...` | All links, or `--select <sel>` with an optional `--attr <name>`. |
| `download <url> <file>` | Save a URL to a new file. |
| `run [--timeout=600] <program> [args]` | Run a program without a shell. |
| `result [id...]` | Print results of an earlier call. Without an id, the latest. |

`search` and `find` skip `.git` and `node_modules`. Selectors support `tag`, `#id`, `.class`, `[attr]`, `[attr=value]` and descendants. Web pages are limited to 5 MiB and long output is cut at 40,000 characters. Pages that need JavaScript show only their initial HTML.

## Results and background use

Each call prints an id per item, then each result as soon as it is ready. Reads, searches and web requests in one call run together.

```console
$ devact read package.json README.md
[7.1] queued read package.json
[7.2] queued read README.md
[7.1] ok package.json: read
...
$ devact web --bg https://example.com   # returns at once
[8.1] queued web https://example.com
$ devact result 8
```

`--wait` does the work in the same process, for sandboxes that stop detached processes. In a read-only sandbox this happens by itself.

Calls that touch the same path run in order. `run` waits for earlier file calls, but later calls do not wait for it. Output is `[id] ok|failed path: message`, with content between `begin` and `end` markers. The exit code is `0` for success, `1` for a failure and `2` for bad usage.

On Windows, `run` cannot start `.cmd` files such as `npm` directly.

## Patch format

- Unified diff, with or without `diff --git` lines and `a/` `b/` prefixes.
- `/dev/null` creates or deletes. `rename from` and `rename to` move a file. `new file mode 100755` makes it executable.
- Missing folders are created. Line endings and a UTF-8 BOM are kept.
- Context must match exactly. A hunk may sit at a different line than its header says, and wrong line counts are accepted.
- Every file is checked before any is written. If a write fails, earlier writes are undone. This does not protect against the process being killed.
- One entry per file. Binary files are not supported.

## Safety

- Patch paths must stay inside the current folder, including through links.
- `rm` refuses the current folder, the home folder and their parents. It does not ask before deleting anything else.

## Job storage

Jobs, including contents read, are kept in `devact-<user>` under the system temporary folder for 24 hours. Set `DEVACT_HOME` to move it.

Keep provider credentials out of `devact` input and output. See [credential setup](providers.md#fish-credentials) for the optional Fish helper.

Web requests need network access. Node uses `HTTPS_PROXY` only when `NODE_USE_ENV_PROXY=1` is set.

## Extending

To add a command:

1. Add its name to `COMMANDS` and `USAGE`.
2. Add its action to `ACTIONS`. It returns a `message` and, if needed, `content`.
3. Build its items in `buildJob`.
4. Add it to the hook pattern in `scripts/gitPostHook.mjs` if it changes files.
5. Add a test to `shell/test_devact.mjs` and a row above.

Ideas not built: a headless browser for JavaScript pages and JSON output.
