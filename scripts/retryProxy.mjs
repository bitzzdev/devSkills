#!/usr/bin/env node
// Local relay between Codex and the API at RETRY_BASE_URL that retries errors forever.
// `ensure` (the prompt hook) starts it in the background; `serve` runs it.
import { spawn } from "node:child_process";
import fs from "node:fs";
import http from "node:http";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const env = process.env;
const PORT = Number(env.RETRY_PROXY_PORT || 47821);
const UPSTREAM = (env.RETRY_BASE_URL || "").replace(/\/+$/, "");
const SHORT_MS = Number(env.RETRY_PROXY_SHORT_MS || 30_000);
const LONG_MS = Number(env.RETRY_PROXY_LONG_MS || 300_000);
const IDLE_MS = Number(env.RETRY_PROXY_IDLE_MS || 300_000);
const LOG = path.join(env.CODEX_HOME || path.join(os.homedir(), ".codex"), "retry-proxy.log");
const NAME = "devskills-retry-proxy";

// 5 retries 30 s apart, one 5 minute break, then every 30 s until it works.
const delayFor = (failures) => (failures === 5 ? LONG_MS : SHORT_MS);
const retryableStatus = (status) => status === 408 || status === 429 || status >= 500;
// Errors that the same request can never get past. Codex has to see these.
const FATAL = /context_length|context_window|invalid_|insufficient_quota|usage_not_included|content_filter|content_policy|cyber_policy/;

const log = (message) => {
  try {
    fs.appendFileSync(LOG, `${new Date().toISOString()} ${message}\n`);
  } catch {}
};
const sleep = (ms, signal) => new Promise((resolve) => {
  const done = () => { clearTimeout(timer); signal.removeEventListener("abort", done); resolve(); };
  const timer = setTimeout(done, ms);
  signal.addEventListener("abort", done);
});

// Returns "wait" while a stream has only lifecycle events, "retry" for an
// error that may pass, and "forward" once the reply has to go to Codex.
function judge(text) {
  for (const block of text.split(/\r?\n\r?\n/).slice(0, -1)) {
    const data = block.split(/\r?\n/).filter((line) => line.startsWith("data:")).map((line) => line.slice(5).trim()).join("\n");
    if (!data) continue;
    let event;
    try {
      event = JSON.parse(data);
    } catch {
      return "forward";
    }
    if (["response.created", "response.in_progress", "response.queued"].includes(event.type)) continue;
    if (event.type !== "error" && event.type !== "response.failed") return "forward";
    const error = event.response?.error ?? event.error ?? event;
    return FATAL.test(`${error.code} ${error.type}`) ? "forward" : "retry";
  }
  return "wait";
}

// One upstream attempt. Resolves to null when it should be retried.
async function attempt(request, body, client, retry) {
  const idle = new AbortController();
  const timer = setTimeout(() => idle.abort(new Error("upstream sent nothing in time")), IDLE_MS);
  const headers = { ...request.headers };
  for (const name of ["host", "connection", "content-length", "accept-encoding", "transfer-encoding"]) delete headers[name];
  try {
    const upstream = await fetch(UPSTREAM + request.url, {
      method: request.method,
      headers,
      body: request.method === "POST" ? body : undefined,
      signal: AbortSignal.any([client, idle.signal]),
    });
    if (retry && retryableStatus(upstream.status)) {
      await upstream.body?.cancel();
      log(`HTTP ${upstream.status}`);
      return null;
    }
    const reader = upstream.body?.getReader();
    const chunks = [];
    if (retry && upstream.ok && upstream.headers.get("content-type")?.includes("text/event-stream")) {
      let verdict = "wait";
      while (verdict === "wait") {
        const { done, value } = await reader.read();
        if (done) throw new Error("stream ended before any output");
        timer.refresh();
        chunks.push(value);
        verdict = judge(Buffer.concat(chunks).toString("utf8"));
      }
      if (verdict === "retry") {
        await reader.cancel();
        log("error event in stream");
        return null;
      }
    }
    return { upstream, reader, chunks, timer };
  } catch (error) {
    clearTimeout(timer);
    if (!client.aborted) log(`${error.message}${error.cause ? `: ${error.cause.message}` : ""}`);
    if (retry) return null;
    throw error;
  }
}

async function relay(request, response) {
  const client = new AbortController();
  response.on("close", () => client.abort());
  const parts = [];
  for await (const part of request) parts.push(part);
  const body = Buffer.concat(parts);
  // Only model calls are retried. Other calls, such as model lists, pass once.
  const retry = request.method === "POST" && request.url.split("?")[0].endsWith("/responses");

  let result = null;
  for (let failures = 0; !client.signal.aborted; failures++) {
    result = await attempt(request, body, client.signal, retry);
    if (result) break;
    if (client.signal.aborted) return;
    log(`retry ${failures + 1} in ${delayFor(failures) / 1000} s`);
    await sleep(delayFor(failures), client.signal);
  }
  if (!result) return;

  const { upstream, reader, chunks, timer } = result;
  const headers = Object.fromEntries(upstream.headers);
  for (const name of ["connection", "content-length", "content-encoding", "transfer-encoding", "keep-alive"]) delete headers[name];
  response.writeHead(upstream.status, headers);
  try {
    for (const chunk of chunks) response.write(chunk);
    while (reader) {
      timer.refresh();
      const { done, value } = await reader.read();
      if (done) break;
      response.write(value);
    }
    response.end();
  } finally {
    clearTimeout(timer);
  }
}

// Returns what is wrong with RETRY_BASE_URL, or null.
function baseUrlProblem() {
  if (!UPSTREAM) return "RETRY_BASE_URL is not set. Set it to your API base URL and start Codex again.";
  const url = URL.parse(UPSTREAM);
  if (!url || !/^https?:$/.test(url.protocol)) return "RETRY_BASE_URL is not an http or https URL.";
  const local = ["127.0.0.1", "localhost"].includes(url.hostname);
  if (local && Number(url.port) === PORT) return "RETRY_BASE_URL points at the retry proxy itself.";
  return null;
}

function serve() {
  const problem = baseUrlProblem();
  if (problem) {
    log(problem);
    console.error(problem);
    process.exit(1);
  }
  const server = http.createServer((request, response) => {
    if (request.url === "/health") return response.end(NAME);
    relay(request, response).catch((error) => {
      log(`relay failed: ${error.message}`);
      // Dropping the connection makes Codex send the request again.
      if (response.headersSent) response.destroy();
      else response.writeHead(502).end();
    });
  });
  server.requestTimeout = 0;
  server.on("error", (error) => {
    if (error.code !== "EADDRINUSE") log(`server failed: ${error.message}`);
    process.exit(error.code === "EADDRINUSE" ? 0 : 1);
  });
  server.listen(PORT, "127.0.0.1", () => log(`listening on ${PORT}`));
}

const running = () => fetch(`http://127.0.0.1:${PORT}/health`, { signal: AbortSignal.timeout(1000) })
  .then((reply) => reply.text())
  .then((text) => text === NAME, () => false);

async function ensure() {
  if (await running()) return;
  const problem = baseUrlProblem();
  if (problem) {
    console.error(problem);
    // Exit code 2 makes Codex block the prompt and show the message.
    process.exitCode = 2;
    return;
  }
  spawn(process.execPath, [fileURLToPath(import.meta.url), "serve"], { detached: true, stdio: "ignore", windowsHide: true }).unref();
  for (let i = 0; i < 50; i++) {
    await new Promise((resolve) => setTimeout(resolve, 100));
    if (await running()) return;
  }
  console.error(`The retry proxy did not start. See ${LOG}`);
  process.exitCode = 1;
}

if (process.argv[2] === "serve") serve();
else if (process.argv[2] === "ensure") await ensure();
else {
  console.error("Usage: retryProxy.mjs serve|ensure");
  process.exitCode = 2;
}
