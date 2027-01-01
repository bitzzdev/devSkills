import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import fs from "node:fs";
import http from "node:http";
import os from "node:os";
import path from "node:path";
import { after, before, test } from "node:test";
import { fileURLToPath } from "node:url";

const script = fileURLToPath(new URL("../scripts/retryProxy.mjs", import.meta.url));
const home = fs.mkdtempSync(path.join(os.tmpdir(), "retry-proxy-"));
const port = 40000 + (process.pid % 10000);
const replies = [];
let hits = 0;
let proxy;

const sse = (...events) => [200, events.map((event) => `data: ${JSON.stringify(event)}\n\n`).join("")];
const upstream = http.createServer((request, response) => {
  hits++;
  const [status, body] = replies.shift() ?? sse({ type: "response.completed" });
  response.writeHead(status, { "content-type": status === 200 ? "text/event-stream" : "application/json" }).end(body);
});
const call = (signal) => fetch(`http://127.0.0.1:${port}/responses`, { method: "POST", body: "{}", signal });
const log = () => fs.readFileSync(path.join(home, "retry-proxy.log"), "utf8");

before(async () => {
  await new Promise((resolve) => upstream.listen(0, "127.0.0.1", resolve));
  proxy = spawn(process.execPath, [script, "serve"], {
    stdio: "ignore",
    env: {
      ...process.env,
      CODEX_HOME: home,
      RETRY_PROXY_PORT: String(port),
      RETRY_BASE_URL: `http://127.0.0.1:${upstream.address().port}`,
      RETRY_PROXY_SHORT_MS: "30",
      RETRY_PROXY_LONG_MS: "300",
    },
  });
  for (let i = 0; i < 100; i++) {
    if (await fetch(`http://127.0.0.1:${port}/health`).then(() => true, () => false)) return;
    await new Promise((resolve) => setTimeout(resolve, 50));
  }
});
after(() => {
  proxy.kill();
  upstream.close();
  fs.rmSync(home, { recursive: true, force: true });
});

test("follows the schedule until the request works", async () => {
  hits = 0;
  replies.push(...Array(9).fill([500, "{}"]));
  const reply = await call();
  assert.equal(reply.status, 200);
  assert.match(await reply.text(), /response\.completed/);
  assert.equal(hits, 10);
  const waits = [...log().matchAll(/in ([\d.]+) s/g)].map((match) => Number(match[1]));
  assert.deepEqual(waits, [0.03, 0.03, 0.03, 0.03, 0.03, 0.3, 0.03, 0.03, 0.03]);
});

test("retries rate limits and errors inside a stream", async () => {
  hits = 0;
  replies.push([429, "{}"], sse({ type: "response.created" }, { type: "response.failed", response: { error: { code: "server_error" } } }));
  assert.match(await (await call()).text(), /response\.completed/);
  assert.equal(hits, 3);
});

test("passes on errors that retrying cannot fix", async () => {
  hits = 0;
  replies.push([401, "{}"]);
  assert.equal((await call()).status, 401);
  replies.push(sse({ type: "response.failed", response: { error: { code: "context_length_exceeded" } } }));
  assert.match(await (await call()).text(), /context_length_exceeded/);
  assert.equal(hits, 2);
});

test("stops retrying when Codex cancels", async () => {
  hits = 0;
  replies.push(...Array(100).fill([500, "{}"]));
  await assert.rejects(call(AbortSignal.timeout(100)));
  await new Promise((resolve) => setTimeout(resolve, 100));
  const seen = hits;
  await new Promise((resolve) => setTimeout(resolve, 200));
  assert.equal(hits, seen);
  replies.length = 0;
});

test("blocks the prompt when RETRY_BASE_URL is missing", async () => {
  const env = { ...process.env, CODEX_HOME: home, RETRY_PROXY_PORT: String(port + 1) };
  delete env.RETRY_BASE_URL;
  const child = spawn(process.execPath, [script, "ensure"], { env });
  let errors = "";
  child.stderr.on("data", (data) => { errors += data; });
  assert.equal(await new Promise((resolve) => child.on("close", resolve)), 2);
  assert.match(errors, /RETRY_BASE_URL is not set/);
});
