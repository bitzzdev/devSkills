import assert from "node:assert/strict";
import { execFile, execFileSync, spawnSync } from "node:child_process";
import http from "node:http";
import { promisify } from "node:util";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { test } from "node:test";
import { fileURLToPath } from "node:url";

const tool = fileURLToPath(new URL("../scripts/devAct.mjs", import.meta.url));
const root = fs.mkdtempSync(path.join(os.tmpdir(), "devact-test-"));
const work = path.join(root, "work dir");
fs.mkdirSync(work);
const env = { ...process.env, DEVACT_HOME: path.join(root, "jobs") };
const act = (args, input = "") => spawnSync(process.execPath, [tool, ...args], { cwd: work, env, input, encoding: "utf8" });
const file = (name) => path.join(work, name);
const text = (name) => fs.readFileSync(file(name), "utf8");
test.after(() => fs.rmSync(root, { recursive: true, force: true }));

test("patch edits, creates folders, renames and deletes", () => {
  fs.writeFileSync(file("a.txt"), "one\r\ntwo\r\n");
  fs.writeFileSync(file("old.txt"), "keep\n");
  fs.writeFileSync(file("gone.txt"), "bye\n");
  const patch = `--- a/a.txt
+++ b/a.txt
@@ -1,9 +1,9 @@
 one
-two
+TWO
--- /dev/null
+++ b/deep/er/new.txt
@@ -0,0 +1 @@
+hi
diff --git a/old.txt b/moved/old.txt
rename from old.txt
rename to moved/old.txt
--- a/gone.txt
+++ /dev/null
@@ -1 +0,0 @@
-bye
`;
  const run = act(["patch", "--wait"], patch);
  assert.equal(run.status, 0, run.stderr + run.stdout);
  assert.equal(text("a.txt"), "one\r\nTWO\r\n");
  assert.equal(text("deep/er/new.txt"), "hi\n");
  assert.equal(text("moved/old.txt"), "keep\n");
  assert.ok(!fs.existsSync(file("old.txt")) && !fs.existsSync(file("gone.txt")));
});

test("a failing hunk changes nothing", () => {
  fs.writeFileSync(file("x.txt"), "x\n");
  fs.writeFileSync(file("y.txt"), "y\n");
  const run = act(["patch"], "--- a/x.txt\n+++ b/x.txt\n@@ -1 +1 @@\n-x\n+X\n--- a/y.txt\n+++ b/y.txt\n@@ -1 +1 @@\n-nope\n+Y\n");
  assert.equal(run.status, 1);
  assert.equal(text("x.txt"), "x\n");
});

test("background jobs keep their order and report by id", () => {
  const patch = act(["patch", "--bg"], "--- /dev/null\n+++ b/order.txt\n@@ -0,0 +1 @@\n+first\n");
  const read = act(["read", "--bg", "order.txt"]);
  const ids = [patch, read].map((run) => run.stdout.match(/\[(\d+\.\d+)\] queued/)[1]);
  const out = execFileSync(process.execPath, [tool, "result", ...ids], { cwd: work, env, encoding: "utf8" });
  assert.match(out, /created/);
  assert.match(out, /begin -----\nfirst\n/);
});

test("new, read several, and rm", () => {
  assert.equal(act(["new", "folder/", "p/q.txt"]).status, 0);
  assert.ok(fs.statSync(file("folder")).isDirectory());
  const read = act(["read", "p/q.txt", "missing", "--wait"]);
  assert.equal(read.status, 1);
  assert.match(read.stdout, /ok p\/q\.txt/);
  assert.match(read.stdout, /failed missing/);
  assert.equal(act(["rm", "folder/", "p"]).status, 0);
  assert.ok(!fs.existsSync(file("p")));
});

test("refuses unsafe paths", () => {
  assert.equal(act(["rm", ".", "--wait"]).status, 1);
  assert.equal(act(["rm", "..", "--wait"]).status, 1);
  assert.equal(act(["patch", "--wait"], "--- /dev/null\n+++ b/../out.txt\n@@ -0,0 +1 @@\n+x\n").status, 1);
  assert.ok(fs.existsSync(work) && !fs.existsSync(path.join(root, "out.txt")));
});

test("results arrive without asking", () => {
  fs.writeFileSync(file("r.txt"), "1\n2\n3\n");
  const run = act(["read", "r.txt:2-3"]);
  assert.match(run.stdout, /queued[\s\S]*lines 2-3 of 3[\s\S]*begin -----\n2\n3\n/);
});

test("move, copy, search, find, info and run", () => {
  fs.writeFileSync(file("m.txt"), "needle\n");
  assert.equal(act(["copy", "m.txt", "sub/c.txt"]).status, 0);
  assert.equal(act(["move", "m.txt", "sub/m.txt"]).status, 0);
  assert.equal(act(["copy", "sub/c.txt", "sub/m.txt"]).status, 1);
  assert.match(act(["search", "need.e", "sub"]).stdout, /2 matches[\s\S]*sub\/c\.txt:1:needle/);
  assert.match(act(["find", "**/*.txt", "sub"]).stdout, /sub\/m\.txt/);
  assert.match(act(["info", "sub/m.txt"]).stdout, /7 bytes, 1 lines, sha256 [0-9a-f]{64}/);
  const run = act(["run", process.execPath, "-e", "console.log(process.argv[1])", "--", "--bg"]);
  assert.match(run.stdout, /exit 0[\s\S]*--bg/);
});

test("web, scrape and download", async () => {
  const page = `<html><head><title>T &amp; U</title><script>var a = "<p>no</p>";</script></head><body>
    <h1>Head</h1><div class="box"><p>Hello <a href="/x">link</a><p>Bye</div></body></html>`;
  const server = http.createServer((request, response) => {
    response.writeHead(request.url === "/missing" ? 404 : 200, { "content-type": "text/html; charset=utf-8" });
    response.end(page);
  });
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  const base = `http://127.0.0.1:${server.address().port}`;
  const call = (...args) => promisify(execFile)(process.execPath, [tool, ...args], { cwd: work, env }).then(
    ({ stdout }) => stdout, (error) => error.stdout);
  try {
    const text = await call("web", `${base}/`);
    assert.match(text, /Title: T & U/);
    assert.match(text, /# Head/);
    assert.ok(text.includes(`[link](${base}/x)`) && !text.includes("var a"));
    assert.ok((await call("scrape", `${base}/`)).includes(`link -> ${base}/x`));
    assert.match(await call("scrape", `${base}/`, "--select", ".box p"), /2 results/);
    assert.match(await call("web", `${base}/missing`), /HTTP 404/);
    assert.match(await call("download", `${base}/`, "page.html"), /saved/);
    assert.equal(text.length > 0 && fs.readFileSync(file("page.html"), "utf8"), page);
  } finally {
    server.close();
  }
});
