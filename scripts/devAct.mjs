#!/usr/bin/env node
// devAct: patch, read, delete and create files with Node.js only. See docs/devact.md.
import { spawn } from "node:child_process";
import { createHash } from "node:crypto";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const USAGE = `Usage: devact <command> [--bg | --wait] ...
  patch [<file.patch> | <patch text>]      apply a unified diff (stdin when omitted)
  read <file>[:from-to]...                 read files or line ranges
  new <path>...                            create empty files, or folders ending in /
  rm <path>...                             delete files and folders
  move <from> <to>                         move or rename, never overwriting
  copy <from> <to>                         copy a file or folder, never overwriting
  search <regex> [<path>...]               search file contents
  find <glob> [<path>...]                  list files by name
  info <path>...                           size, lines and SHA-256
  web <url>...                             page content as readable text
  scrape <url>... [--select <sel>] [--attr <name>]   links, or elements matching a selector
  download <url> <file>                    save a URL to a new file
  run [--timeout=<seconds>] <program> [arg...]       run a program
  result [<id>...]                         print results of an earlier call`;
const COMMANDS = new Set(["patch", "read", "new", "rm", "move", "copy", "search", "find", "info", "web", "scrape", "download", "run", "result"]);
const KEEP_MS = 24 * 60 * 60 * 1000;
const WEB_LIMIT = 5 * 1024 * 1024;
const OUTPUT_LIMIT = 40_000;
const SKIPPED = new Set([".git", "node_modules"]);
const user = process.getuid?.() ?? os.userInfo().username;
const store = process.env.DEVACT_HOME || path.join(os.tmpdir(), `devact-${user}`);

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
const fail = (message) => { throw new Error(message); };

function fullPath(input) {
  const expanded = input === "~" || /^~[\\/]/.test(input) ? os.homedir() + input.slice(1) : input;
  return path.resolve(expanded);
}
const fold = (file) => (process.platform === "linux" ? file : file.toLowerCase());
const contains = (parent, child) => {
  const relative = path.relative(fold(parent), fold(child));
  return relative === "" || (!relative.startsWith(`..${path.sep}`) && relative !== ".." && !path.isAbsolute(relative));
};

// ---- patch parsing and applying ----

function patchPath(raw) {
  let name = raw.split("\t")[0].trim();
  if (name.startsWith('"')) name = JSON.parse(name);
  return name === "/dev/null" ? null : name;
}
const unprefix = (name) => name?.replace(/^[ab]\//, "") ?? null;

function parsePatch(text) {
  const lines = text.replace(/\r\n/g, "\n").replace(/\n+$/, "").split("\n");
  const files = [];
  let file = null;
  const isHeader = (i) => lines[i]?.startsWith("--- ") && lines[i + 1]?.startsWith("+++ ");
  const start = () => { file = { from: undefined, to: undefined, hunks: [], mode: null, rename: false }; files.push(file); };
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i];
    if (line.startsWith("diff --git ")) {
      start();
      const match = line.match(/^diff --git a\/(.+) b\/(.+)$/);
      if (match) [, file.from, file.to] = match;
    } else if (/^new file mode \d+/.test(line) && file) {
      file.from = null;
      file.mode = line.split(" ").pop();
    } else if (/^deleted file mode /.test(line) && file) {
      file.to = null;
    } else if (/^new mode \d+/.test(line) && file) {
      file.mode = line.split(" ").pop();
    } else if (line.startsWith("rename from ") && file) {
      file.from = line.slice(12);
      file.rename = true;
    } else if (line.startsWith("rename to ") && file) {
      file.to = line.slice(10);
      file.rename = true;
    } else if (/^(GIT binary patch|Binary files )/.test(line)) {
      fail("binary patches are not supported");
    } else if (isHeader(i)) {
      let from = patchPath(line.slice(4));
      let to = patchPath(lines[++i].slice(4));
      if ((from === null || from.startsWith("a/")) && (to === null || to.startsWith("b/"))) [from, to] = [unprefix(from), unprefix(to)];
      // A header belongs to the open `diff --git` entry only when it names the same file.
      const sameEntry = file && !file.headed && !file.hunks.length
        && (from === null || from === file.from) && (to === null || to === file.to);
      if (!sameEntry) start();
      Object.assign(file, { from, to, headed: true });
    } else if (line.startsWith("@@")) {
      if (!file) fail(`hunk before any file header at line ${i + 1}`);
      const match = line.match(/^@@ -(\d+)(?:,(\d+))? \+\d+(?:,\d+)? @@/);
      if (!match) fail(`bad hunk header at line ${i + 1}: ${line}`);
      const hunk = { line: Number(match[1]), insertAfter: match[2] === "0", old: [], next: [], oldNoEol: false, newNoEol: false };
      let last = " ";
      while (i + 1 < lines.length) {
        const body = lines[i + 1];
        if (body.startsWith("@@") || body.startsWith("diff --git ") || (isHeader(i + 1) && lines[i + 3]?.startsWith("@@"))) break;
        const mark = body === "" ? " " : body[0];
        if (!" +-\\".includes(mark)) fail(`bad patch line ${i + 2}: ${body}`);
        i++;
        if (mark === "\\") {
          if (last !== "+") hunk.oldNoEol = true;
          if (last !== "-") hunk.newNoEol = true;
          continue;
        }
        if (mark !== "+") hunk.old.push(body.slice(1));
        if (mark !== "-") hunk.next.push(body.slice(1));
        last = mark;
      }
      file.hunks.push(hunk);
    }
  }
  if (!files.length) fail("no file changes found in patch");
  for (const entry of files) {
    if (!entry.from && !entry.to) fail("patch entry has no file path");
    for (const name of [entry.from, entry.to]) {
      if (name && !contains(process.cwd(), path.resolve(name))) fail(`patch path leaves the current folder: ${name}`);
    }
  }
  const names = files.flatMap((entry) => [...new Set([entry.from, entry.to].filter(Boolean))]);
  if (new Set(names).size !== names.length) fail("a file appears twice in the patch; merge its hunks");
  return files;
}

function readText(file) {
  const bytes = fs.readFileSync(file);
  const text = bytes.toString("utf8");
  if (bytes.includes(0) || !Buffer.from(text, "utf8").equals(bytes)) fail(`not a UTF-8 text file: ${file}`);
  return text;
}

function applyHunks(source, hunks, name) {
  const bom = source.startsWith("\uFEFF") ? "\uFEFF" : "";
  const eol = source.includes("\r\n") ? "\r\n" : "\n";
  let body = source.slice(bom.length);
  let finalEol = body === "" || body.endsWith("\n");
  if (body.endsWith("\n")) body = body.slice(0, body.endsWith("\r\n") ? -2 : -1);
  const lines = source.length === bom.length ? [] : body.split(/\r?\n/);
  let offset = 0;
  let floor = 0;
  for (const [index, hunk] of hunks.entries()) {
    const wanted = hunk.insertAfter ? hunk.line : hunk.line - 1;
    const matches = (at) => at >= floor && at + hunk.old.length <= lines.length && hunk.old.every((line, i) => lines[at + i] === line)
      && (!hunk.oldNoEol || (at + hunk.old.length === lines.length && !finalEol));
    let at = -1;
    for (let distance = 0; distance <= lines.length && at < 0; distance++) {
      if (matches(wanted + offset - distance)) at = wanted + offset - distance;
      else if (matches(wanted + offset + distance)) at = wanted + offset + distance;
    }
    if (at < 0) fail(`hunk ${index + 1} does not match ${name}; read the file again`);
    const atEnd = at + hunk.old.length === lines.length;
    lines.splice(at, hunk.old.length, ...hunk.next);
    offset = at - wanted + hunk.next.length - hunk.old.length;
    floor = at + hunk.next.length;
    if (atEnd) finalEol = !hunk.newNoEol;
  }
  return lines.length ? bom + lines.join(eol) + (finalEol ? eol : "") : bom;
}

// Every change is computed before the first write, so a bad hunk changes nothing.
function applyPatch(files) {
  const plan = files.map(({ from, to, hunks, mode, rename }) => {
    const source = from && path.resolve(from);
    const target = to && path.resolve(to);
    for (const file of [source, target]) {
      if (!file) continue;
      let existing = file;
      while (!fs.existsSync(existing)) existing = path.dirname(existing);
      if (!contains(fs.realpathSync(process.cwd()), fs.realpathSync(existing))) fail(`path links outside the current folder: ${file}`);
    }
    if (source && !fs.existsSync(source)) fail(`file not found: ${from}`);
    if (target && target !== source && fs.existsSync(target)) fail(`file already exists: ${to}`);
    const content = applyHunks(source ? readText(source) : "", hunks, from ?? to);
    if (!target && content.replace("\uFEFF", "") !== "") fail(`delete patch does not remove all of ${from}`);
    const action = !source ? "created" : !target ? "deleted" : rename && source !== target ? "renamed" : "patched";
    return { source, target, content, mode, action };
  });
  const undo = [];
  const remember = (file) => {
    const before = fs.existsSync(file) ? { bytes: fs.readFileSync(file), mode: fs.statSync(file).mode } : null;
    undo.push(() => {
      if (!before) return fs.rmSync(file, { force: true });
      fs.writeFileSync(file, before.bytes);
      fs.chmodSync(file, before.mode);
    });
  };
  try {
    for (const { source, target, content, mode } of plan) {
      if (target) {
        const oldMode = source ? fs.statSync(source).mode : null;
        remember(target);
        fs.mkdirSync(path.dirname(target), { recursive: true });
        fs.writeFileSync(target, content);
        if (mode) fs.chmodSync(target, mode.endsWith("755") ? 0o755 : 0o644);
        else if (oldMode) fs.chmodSync(target, oldMode);
      }
      if (source && source !== target) {
        remember(source);
        fs.rmSync(source);
      }
    }
  } catch (error) {
    for (const step of undo.reverse()) step();
    throw error;
  }
  return plan.map(({ action }) => action);
}

// ---- operations ----

function remove(target) {
  const protectedPaths = [process.cwd(), os.homedir()];
  if (protectedPaths.some((guarded) => contains(target, guarded))) fail("refusing to delete the current folder, home folder or a parent of them");
  const stat = fs.lstatSync(target);
  fs.rmSync(target, { recursive: stat.isDirectory(), force: false });
  return stat.isDirectory() ? "deleted folder" : "deleted file";
}

function create(target, folder) {
  if (fs.existsSync(target)) {
    if (fs.statSync(target).isDirectory() !== folder) fail(`exists as a ${folder ? "file" : "folder"}`);
    return "already exists";
  }
  fs.mkdirSync(folder ? target : path.dirname(target), { recursive: true });
  if (!folder) fs.writeFileSync(target, "", { flag: "wx" });
  return folder ? "created folder" : "created file";
}

const clip = (text) => (text.length > OUTPUT_LIMIT ? `${text.slice(0, OUTPUT_LIMIT)}\n[cut at ${OUTPUT_LIMIT} of ${text.length} characters]` : text);

function read({ full, range }) {
  const text = readText(full);
  if (!range) return { message: "read", content: text };
  const lines = text.replace(/\n$/, "").split("\n");
  const [from, to] = range;
  if (from < 1 || to < from || from > lines.length) fail(`bad line range; the file has ${lines.length} lines`);
  return { message: `lines ${from}-${Math.min(to, lines.length)} of ${lines.length}`, content: lines.slice(from - 1, to).join("\n") };
}

function transfer(op, { full, to }) {
  if (fs.existsSync(to)) fail(`destination already exists: ${to}`);
  if (contains(full, to)) fail("destination is inside the source");
  const stat = fs.lstatSync(full);
  if (op === "move" && [process.cwd(), os.homedir()].some((guarded) => contains(full, guarded))) fail("refusing to move the current folder, home folder or a parent of them");
  fs.mkdirSync(path.dirname(to), { recursive: true });
  const copy = () => fs.cpSync(full, to, { recursive: stat.isDirectory(), errorOnExist: true, force: false, verbatimSymlinks: true });
  if (op === "copy") {
    copy();
    return { message: `copied to ${to}` };
  }
  try {
    fs.renameSync(full, to);
  } catch (error) {
    if (error.code !== "EXDEV") throw error;
    copy();
    fs.rmSync(full, { recursive: true });
  }
  return { message: `moved to ${to}` };
}

function* walk(start) {
  const stat = fs.statSync(start);
  if (!stat.isDirectory()) return yield start;
  for (const entry of fs.readdirSync(start, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name))) {
    const next = path.join(start, entry.name);
    if (entry.isDirectory()) {
      if (!SKIPPED.has(entry.name)) yield* walk(next);
    } else if (entry.isFile()) yield next;
  }
}

function globPattern(glob) {
  const source = glob.replace(/\*\*\/|\*\*|\*|\?|[.+^${}()|[\]\\]/g, (token) =>
    ({ "**/": "(?:.*/)?", "**": ".*", "*": "[^/]*", "?": "[^/]" })[token] ?? `\\${token}`);
  return new RegExp(`^${source}$`);
}

function search({ full, pattern }, op) {
  const found = [];
  const expression = op === "find" ? globPattern(pattern) : new RegExp(pattern);
  for (const file of walk(full)) {
    const relative = (path.relative(process.cwd(), file) || file).split(path.sep).join("/");
    if (op === "find") {
      if (expression.test(pattern.includes("/") ? relative : path.basename(file))) found.push(relative);
      continue;
    }
    let text;
    try {
      if (fs.statSync(file).size > WEB_LIMIT) continue;
      text = readText(file);
    } catch { continue; }
    text.split(/\r?\n/).forEach((line, i) => expression.test(line) && found.push(`${relative}:${i + 1}:${line.slice(0, 300)}`));
  }
  return { message: `${found.length} ${op === "find" ? "files" : "matches"}`, content: clip(found.join("\n")) };
}

function info({ full }) {
  const stat = fs.statSync(full);
  if (stat.isDirectory()) return { message: `folder, ${fs.readdirSync(full).length} entries` };
  const bytes = fs.readFileSync(full);
  const lines = bytes.toString("utf8").split("\n").length - 1;
  return { message: `${stat.size} bytes, ${lines} lines, sha256 ${createHash("sha256").update(bytes).digest("hex")}` };
}

// ---- web ----

async function request(url) {
  if (!/^https?:$/.test(new URL(url).protocol)) fail("only http and https URLs are supported");
  const response = await fetch(url, { signal: AbortSignal.timeout(30_000), headers: { "user-agent": "devact/1", accept: "text/html,*/*;q=0.8" } });
  if (!response.ok) fail(`HTTP ${response.status} ${response.statusText}`);
  const chunks = [];
  let size = 0;
  for await (const chunk of response.body ?? []) {
    if ((size += chunk.length) > WEB_LIMIT) fail(`response is larger than ${WEB_LIMIT} bytes`);
    chunks.push(chunk);
  }
  return { bytes: Buffer.concat(chunks), type: response.headers.get("content-type") ?? "", url: response.url };
}

const ENTITIES = { amp: "&", lt: "<", gt: ">", quot: '"', apos: "'", nbsp: " " };
const decode = (text) => text.replace(/&(#x?[0-9a-f]+|\w+);/gi, (whole, name) => {
  if (name[0] !== "#") return ENTITIES[name.toLowerCase()] ?? whole;
  const code = name[1].toLowerCase() === "x" ? parseInt(name.slice(2), 16) : Number(name.slice(1));
  return code <= 0x10ffff ? String.fromCodePoint(code) : whole;
});
const VOID = new Set("area base br col embed hr img input link meta source track wbr".split(" "));
const RAW = new Set(["script", "style", "textarea", "title"]);

// A small tolerant parser: enough for text extraction and simple selectors.
function parseHtml(html) {
  const root = { tag: "#root", attrs: {}, children: [], parent: null };
  let node = root;
  const token = /<!--[\s\S]*?-->|<![^>]*>|<\/([a-zA-Z][\w:-]*)\s*>|<([a-zA-Z][\w:-]*)((?:\s+[^\s"'>\/=]+(?:\s*=\s*(?:"[^"]*"|'[^']*'|[^\s>]+))?|\s|\/)*)>/g;
  let last = 0;
  const text = (end) => end > last && node.children.push(decode(html.slice(last, end)));
  for (let match; (match = token.exec(html)); ) {
    text(match.index);
    last = token.lastIndex;
    const [, closing, opening, rawAttrs = ""] = match;
    if (closing) {
      let open = node;
      while (open && open.tag !== closing.toLowerCase()) open = open.parent;
      if (open?.parent) node = open.parent;
    } else if (opening) {
      const tag = opening.toLowerCase();
      const attrs = {};
      for (const [, key, a, b, c] of rawAttrs.matchAll(/([^\s"'>\/=]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+)))?/g)) attrs[key.toLowerCase()] = decode(a ?? b ?? c ?? "");
      if ((tag === "p" || tag === "li") && node.tag === tag) node = node.parent;
      const child = { tag, attrs, children: [], parent: node };
      node.children.push(child);
      if (RAW.has(tag)) {
        const close = new RegExp(`</${tag}\\s*>`, "ig");
        close.lastIndex = last;
        const end = close.exec(html);
        child.children.push(html.slice(last, end?.index ?? html.length));
        last = token.lastIndex = end ? close.lastIndex : html.length;
      } else if (!VOID.has(tag) && !/\/\s*$/.test(rawAttrs)) node = child;
    }
  }
  text(html.length);
  return root;
}

function* elements(node) {
  for (const child of node.children) {
    if (typeof child === "string") continue;
    yield child;
    yield* elements(child);
  }
}

const BLOCK = new Set("address article aside blockquote br dd div dl dt figure footer h1 h2 h3 h4 h5 h6 header hr li main nav ol p pre section table tr ul".split(" "));
const HIDDEN = new Set(["script", "style", "noscript", "template", "svg", "head"]);

function textOf(node, base) {
  if (typeof node === "string") return node.replace(/\s+/g, " ");
  if (HIDDEN.has(node.tag)) return "";
  if (node.tag === "pre") {
    const raw = (n) => (typeof n === "string" ? n : n.children.map(raw).join(""));
    return `\n\`\`\`\n${raw(node)}\n\`\`\`\n`;
  }
  let text = node.children.map((child) => textOf(child, base)).join("");
  if (/^h[1-6]$/.test(node.tag)) text = `${"#".repeat(Number(node.tag[1]))} ${text.trim()}`;
  if (node.tag === "li") text = `- ${text.trim()}`;
  if (node.tag === "td" || node.tag === "th") text = `${text} | `;
  if (node.tag === "a" && node.attrs.href && text.trim()) text = `[${text.trim()}](${absolute(node.attrs.href, base)})`;
  return BLOCK.has(node.tag) ? `\n${text}\n` : text;
}
const tidy = (text) => text.replace(/[ \t]+\n/g, "\n").replace(/\n[ \t]+/g, "\n").replace(/\n{3,}/g, "\n\n").trim();

function absolute(href, base) {
  try { return new URL(href, base).href; } catch { return href; }
}

// Selectors: tag, #id, .class, [attr], [attr=value], and spaces for descendants.
function selector(source) {
  const parts = source.trim().split(/\s+/).map((part) => {
    const pieces = part.match(/^[\w-]+|^\*|[#.][\w-]+|\[[\w:-]+(?:=(?:"[^"]*"|'[^']*'|[^\]]*))?\]/g) ?? [];
    if (pieces.join("") !== part) fail(`unsupported selector: ${source}`);
    return (node) => pieces.every((piece) => {
      if (piece === "*") return true;
      if (piece[0] === "#") return node.attrs.id === piece.slice(1);
      if (piece[0] === ".") return (node.attrs.class ?? "").split(/\s+/).includes(piece.slice(1));
      if (piece[0] !== "[") return node.tag === piece.toLowerCase();
      const [, key, value] = piece.match(/^\[([\w:-]+)(?:=["']?(.*?)["']?)?\]$/);
      return value === undefined ? key in node.attrs : node.attrs[key] === value;
    });
  });
  return (node) => {
    let i = parts.length - 1;
    if (!parts[i](node)) return false;
    for (let up = node.parent; up && i > 0; up = up.parent) if (parts[i - 1](up)) i--;
    return i === 0;
  };
}

async function web(item) {
  const page = await request(item.url);
  if (!/^(text\/|application\/([\w.+-]*(json|xml)|javascript))/i.test(page.type || "text/plain")) fail(`not a text page (${page.type}); use download`);
  const charset = page.type.match(/charset=["']?([\w-]+)/i)?.[1] ?? "utf-8";
  const body = new TextDecoder(charset).decode(page.bytes);
  if (!/html/i.test(page.type)) return { message: page.url, content: clip(body) };
  const tree = parseHtml(body);
  const title = [...elements(tree)].find((node) => node.tag === "title")?.children.join("").trim();
  return { message: page.url, content: clip(`${title ? `Title: ${decode(title)}\n\n` : ""}${tidy(textOf(tree, page.url))}`) };
}

async function scrape(item) {
  const page = await request(item.url);
  const matches = selector(item.select ?? "a[href]");
  const attr = item.attr ?? (item.select ? null : "href");
  const found = [...elements(parseHtml(page.bytes.toString("utf8")))].filter(matches).map((node) => {
    if (!attr) return tidy(textOf(node, page.url)).replace(/\n+/g, " ");
    const value = node.attrs[attr];
    if (value === undefined) return "";
    const resolved = attr === "href" || attr === "src" ? absolute(value, page.url) : value;
    return item.select ? resolved : `${tidy(textOf(node, page.url)).replace(/^\[|\]\([^)]*\)$/g, "")} -> ${resolved}`;
  }).filter(Boolean);
  return { message: `${found.length} results from ${page.url}`, content: clip([...new Set(found)].join("\n")) };
}

async function download(item) {
  if (fs.existsSync(item.full)) fail("destination already exists");
  const page = await request(item.url);
  fs.mkdirSync(path.dirname(item.full), { recursive: true });
  fs.writeFileSync(item.full, page.bytes, { flag: "wx" });
  return { message: `saved ${page.bytes.length} bytes` };
}

function execute({ argv, timeout }) {
  return new Promise((resolve, reject) => {
    const child = spawn(argv[0], argv.slice(1), { stdio: ["ignore", "pipe", "pipe"], windowsHide: true });
    let output = "";
    const keep = (chunk) => { output = (output + chunk).slice(-OUTPUT_LIMIT); };
    child.stdout.setEncoding("utf8").on("data", keep);
    child.stderr.setEncoding("utf8").on("data", keep);
    const timer = setTimeout(() => child.kill(), timeout * 1000);
    child.on("error", reject);
    child.on("close", (code, signal) => {
      clearTimeout(timer);
      resolve({ status: code === 0 ? "ok" : "failed", message: signal ? `stopped by ${signal}` : `exit ${code}`, content: output });
    });
  });
}

const ACTIONS = {
  read,
  new: (item) => ({ message: create(item.full, item.folder) }),
  rm: (item) => ({ message: remove(item.full) }),
  move: (item) => transfer("move", item),
  copy: (item) => transfer("copy", item),
  search: (item) => search(item, "search"),
  find: (item) => search(item, "find"),
  info,
  web,
  scrape,
  download,
  run: execute,
};
const PARALLEL = new Set(["read", "info", "search", "find", "web", "scrape"]);

async function run(job, onItem) {
  if (job.op === "patch") {
    try {
      const actions = applyPatch(job.files);
      job.items.forEach((item, i) => Object.assign(item, { status: "ok", message: actions[i] ?? "renamed" }));
    } catch (error) {
      job.items.forEach((item) => Object.assign(item, { status: "failed", message: `patch not applied: ${error.message}` }));
    }
    return onItem();
  }
  const attempt = async (item) => {
    try {
      Object.assign(item, { status: "ok" }, await ACTIONS[job.op](item));
    } catch (error) {
      Object.assign(item, { status: "failed", message: error.cause?.message ? `${error.message}: ${error.cause.message}` : error.message });
    }
    onItem();
  };
  if (PARALLEL.has(job.op)) await Promise.all(job.items.map(attempt));
  else for (const item of job.items) await attempt(item);
}

// ---- job store ----

const jobDir = (n) => path.join(store, String(n));
const jobNumbers = () => fs.readdirSync(store).filter((name) => /^\d+$/.test(name)).map(Number).sort((a, b) => a - b);

function save(job) {
  const temp = path.join(jobDir(job.n), `state.${process.pid}.tmp`);
  fs.writeFileSync(temp, JSON.stringify(job), { mode: 0o600 });
  for (let tries = 0; ; tries++) {
    try {
      return fs.renameSync(temp, path.join(jobDir(job.n), "state.json"));
    } catch (error) {
      if (tries >= 20) throw error;
      Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 25);
    }
  }
}

function load(n) {
  try {
    return JSON.parse(fs.readFileSync(path.join(jobDir(n), "state.json"), "utf8"));
  } catch {
    return null;
  }
}

function alive(n, job) {
  if (job?.pid) {
    try { process.kill(job.pid, 0); return true; } catch (error) { return error.code === "EPERM"; }
  }
  try { return Date.now() - fs.statSync(jobDir(n)).mtimeMs < 10_000; } catch { return false; }
}

function openStore() {
  fs.mkdirSync(store, { recursive: true, mode: 0o700 });
  if (process.getuid && fs.statSync(store).uid !== process.getuid()) fail(`job folder is owned by another user: ${store}`);
  for (const n of jobNumbers()) {
    try {
      if (Date.now() - fs.statSync(jobDir(n)).mtimeMs > KEEP_MS && load(n)?.done !== false) fs.rmSync(jobDir(n), { recursive: true, force: true });
    } catch { /* removed by another process */ }
  }
}

function allocate() {
  for (let n = (jobNumbers().at(-1) ?? 0) + 1; ; n++) {
    try {
      fs.mkdirSync(jobDir(n), { mode: 0o700 });
      return n;
    } catch (error) {
      if (error.code !== "EEXIST") throw error;
    }
  }
}

// Jobs that touch the same paths run in the order they were submitted.
// `run` may touch anything, so it waits for every earlier file job.
async function waitForEarlier(job) {
  const overlaps = (other) => other.op !== "run" && (job.op === "run"
    || other.items.some((a) => job.items.some((b) => a.full && b.full && (contains(a.full, b.full) || contains(b.full, a.full)))));
  for (const n of jobNumbers().filter((n) => n < job.n)) {
    for (;;) {
      const other = load(n);
      if (other?.done || (other && !overlaps(other)) || !alive(n, other)) break;
      await sleep(20);
    }
  }
}

async function worker(n) {
  const job = load(n);
  job.pid = process.pid;
  save(job);
  process.chdir(job.cwd);
  await waitForEarlier(job);
  await run(job, () => save(job));
  job.done = true;
  delete job.files;
  save(job);
}

// ---- command line ----

function print(id, item) {
  console.log(`[${id}] ${item.status} ${item.path}: ${item.message}`);
  if (item.content !== undefined) {
    process.stdout.write(`----- ${id} begin -----\n${item.content}${item.content.endsWith("\n") || !item.content ? "" : "\n"}----- ${id} end -----\n`);
  }
  if (item.status !== "ok") process.exitCode = 1;
}

// Prints each item as soon as the worker has finished it.
async function follow(n, only) {
  const printed = new Set();
  for (;;) {
    let job = load(n);
    const dead = !job?.done && !alive(n, job);
    if (dead) job = load(n);
    job?.items.forEach((item, i) => {
      if (item.hidden || !item.status || printed.has(i) || (only !== undefined && only !== i)) return;
      printed.add(i);
      print(`${n}.${i + 1}`, item);
    });
    if (job?.done) {
      if (only !== undefined && !printed.has(only)) fail(`unknown id: ${n}.${only + 1}`);
      return;
    }
    if (dead) fail(`worker for job ${n} stopped before finishing; check the files, then rerun with --wait`);
    await sleep(20);
  }
}

async function result(ids) {
  openStore();
  if (!ids.length) ids = jobNumbers().slice(-1).map(String);
  if (!ids.length) fail("no jobs");
  for (const id of ids) {
    const [n, index] = id.split(".").map(Number);
    if (!fs.existsSync(jobDir(n))) fail(`unknown id: ${id}`);
    await follow(n, index ? index - 1 : undefined);
  }
}

function patchText(args) {
  if (!args.length) {
    if (process.stdin.isTTY) fail("no patch given");
    return fs.readFileSync(0, "utf8");
  }
  if (args.length > 1) fail("pass one patch; put several files in the same patch");
  return args[0].includes("\n") ? args[0] : readText(fullPath(args[0]));
}

// Removes --bg, --wait and named options. For `run`, only leading ones are ours.
function options(op, args) {
  const found = { rest: [] };
  const named = op === "scrape" ? ["select", "attr"] : op === "run" ? ["timeout"] : [];
  for (let i = 0; i < args.length; i++) {
    const [flag, inline] = args[i].split(/=(.*)/s);
    if (flag === "--bg" || flag === "--wait") found[flag.slice(2)] = true;
    else if (flag.startsWith("--") && named.includes(flag.slice(2))) found[flag.slice(2)] = inline ?? args[++i] ?? fail(`${flag} needs a value`);
    else if (op === "run") {
      found.rest = args.slice(i);
      break;
    } else found.rest.push(args[i]);
  }
  return found;
}

function buildJob(op, opts) {
  const args = opts.rest;
  const job = { op, cwd: process.cwd(), pid: null, done: false, items: [] };
  const need = (count, usage) => (args.length >= count ? args : fail(`usage: devact ${op} ${usage}`));
  const pathItem = (arg) => ({ path: arg, full: fullPath(arg) });
  if (op === "patch") {
    job.files = parsePatch(patchText(args));
    job.items = job.files.map(({ from, to }) => ({ path: to ?? from, full: path.resolve(to ?? from) }));
    // Hidden items keep the old name of a rename in the ordering check.
    for (const { from, to } of job.files) if (from && to && from !== to) job.items.push({ path: from, full: path.resolve(from), hidden: true });
  } else if (op === "read") {
    job.items = need(1, "<file>...").map((arg) => {
      const match = arg.match(/^(.+):(\d+)-(\d+)$/);
      return match ? { ...pathItem(match[1]), path: arg, range: [Number(match[2]), Number(match[3])] } : pathItem(arg);
    });
  } else if (op === "move" || op === "copy") {
    if (args.length !== 2) fail(`usage: devact ${op} <from> <to>`);
    const item = { ...pathItem(args[0]), to: fullPath(args[1]) };
    job.items = [item, { path: args[1], full: item.to, hidden: true }];
  } else if (op === "search" || op === "find") {
    const [pattern, ...roots] = need(1, "<pattern> [<path>...]");
    job.items = (roots.length ? roots : ["."]).map((arg) => ({ ...pathItem(arg), pattern }));
  } else if (op === "web" || op === "scrape") {
    job.items = need(1, "<url>...").map((url) => ({ path: url, url, full: null, select: opts.select, attr: opts.attr }));
  } else if (op === "download") {
    if (args.length !== 2) fail("usage: devact download <url> <file>");
    job.items = [{ ...pathItem(args[1]), url: args[0] }];
  } else if (op === "run") {
    const timeout = Number(opts.timeout ?? 600);
    if (!(timeout > 0)) fail("--timeout needs a positive number of seconds");
    job.items = [{ path: need(1, "<program> [arg...]").join(" "), argv: args, timeout, full: null }];
  } else {
    job.items = need(1, "<path>...").map((arg) => ({ ...pathItem(arg), folder: /[\\/]$/.test(arg) }));
  }
  return job;
}

async function main(argv) {
  if (argv[0] === "__worker") return worker(Number(argv[1]));
  const [op, ...rest] = argv;
  if (!COMMANDS.has(op)) {
    console.error(USAGE);
    process.exitCode = 2;
    return;
  }
  if (op === "result") return result(rest);
  const opts = options(op, rest);
  const job = buildJob(op, opts);

  try {
    openStore();
    job.n = allocate();
  } catch (error) {
    // A read-only sandbox has no job folder: do the work here instead.
    if (opts.bg || !["EROFS", "EACCES", "EPERM"].includes(error.code)) throw error;
    await run(job, () => {});
    job.items.forEach((item, i) => item.hidden || print(`0.${i + 1}`, item));
    return;
  }
  if (opts.wait) job.pid = process.pid;
  save(job);
  job.items.forEach((item, i) => item.hidden || console.log(`[${job.n}.${i + 1}] queued ${op} ${item.path}`));
  if (opts.wait) {
    await worker(job.n);
    return follow(job.n);
  }
  spawn(process.execPath, [fileURLToPath(import.meta.url), "__worker", String(job.n)], { detached: true, stdio: "ignore", windowsHide: true }).unref();
  if (!opts.bg) await follow(job.n);
}

main(process.argv.slice(2)).catch((error) => {
  console.error(`devact: ${error.message}`);
  process.exitCode = 1;
});
