import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { createInterface } from "node:readline";

const { transport } = JSON.parse(readFileSync(process.argv[2], "utf8"));
const hooks = JSON.parse(readFileSync(join(process.env.CODEX_HOME, "hooks.json"), "utf8"));
const hook = hooks.hooks.UserPromptSubmit[0].hooks.find(entry => entry.type === "mcp_tool");
const server = spawn(transport.command, transport.args, { stdio: ["pipe", "pipe", "inherit"] });
const replies = createInterface({ input: server.stdout })[Symbol.asyncIterator]();
const deadline = setTimeout(() => server.kill(), 45_000);
let id = 0;

function send(message) {
  server.stdin.write(JSON.stringify({ jsonrpc: "2.0", ...message }) + "\n");
}

async function request(method, params) {
  const requestId = ++id;
  send({ id: requestId, method, params });
  while (true) {
    const { done, value } = await replies.next();
    assert.ok(!done, `Server closed before replying to ${method}`);
    const response = JSON.parse(value);
    if (response.id !== requestId) continue;
    assert.ok(!response.error, `MCP request failed: ${method}`);
    return response.result;
  }
}

try {
  await request("initialize", {
    protocolVersion: "2024-11-05",
    capabilities: {},
    clientInfo: { name: "devskills-hook-test", version: "1.0.0" },
  });
  send({ method: "notifications/initialized" });
  const result = await request("tools/call", { name: hook.tool, arguments: hook.input });
  assert.equal(result.isError ?? false, false);
  assert.deepEqual(JSON.parse(result.content[0].text), { continue: true });
  assert.equal(result.structuredContent.thoughtHistoryLength, 1);

  const normal = await request("tools/call", {
    name: hook.tool,
    arguments: { ...hook.input, thought: "Test a normal Sequential Thinking tool call." },
  });
  assert.equal(JSON.parse(normal.content[0].text).thoughtHistoryLength, 2);
} finally {
  clearTimeout(deadline);
  server.stdin.end();
}
