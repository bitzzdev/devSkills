import { spawn } from "node:child_process";
import { once } from "node:events";
import { join } from "node:path";
import { createInterface } from "node:readline";
import { isDeepStrictEqual } from "node:util";

async function withConfig(home, edit) {
  const server = spawn("codex", ["app-server", "--listen", "stdio://"], {
    cwd: home,
    env: { ...process.env, CODEX_HOME: home },
    stdio: ["pipe", "pipe", "ignore"],
  });
  const lines = createInterface({ input: server.stdout });
  const replies = lines[Symbol.asyncIterator]();
  const deadline = setTimeout(() => server.kill("SIGKILL"), 30_000);
  let id = 0;
  server.stdin.on("error", () => {});

  function send(message) {
    server.stdin.write(JSON.stringify(message) + "\n");
  }

  async function request(method, params) {
    const requestId = ++id;
    send({ id: requestId, method, params });
    while (true) {
      const line = await replies.next();
      if (line.done) break;
      const reply = JSON.parse(line.value);
      if (reply.id !== requestId) continue;
      if (reply.error) throw new Error(`${method} failed (code ${reply.error.code})`);
      return reply.result;
    }
    throw new Error(`Codex app-server exited before replying to ${method}`);
  }

  try {
    await once(server, "spawn");
    await request("initialize", {
      clientInfo: { name: "devskills-installer", version: "1.0.0" },
    });
    send({ method: "initialized" });
    const response = await request("config/read", { includeLayers: true });
    const config = response.layers.find(layer => layer.name.type === "user")?.config ?? {};
    return await edit(config, request);
  } finally {
    clearTimeout(deadline);
    lines.close();
    server.stdin.destroy();
    server.kill();
  }
}

function isTable(value) {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}

function collectEdits(template, current, parent = []) {
  return Object.entries(template).flatMap(([key, value]) => {
    const path = [...parent, JSON.stringify(key)];
    const existing = Object.hasOwn(current, key) ? current[key] : undefined;
    if (isDeepStrictEqual(value, existing)) return [];
    if (isTable(value) && isTable(existing)) {
      return collectEdits(value, existing, path);
    }
    return [{ keyPath: path.join("."), value, mergeStrategy: "replace" }];
  });
}

try {
  const work = process.argv[2];
  const template = await withConfig(join(work, "template"), config => config);
  await withConfig(join(work, "local"), async (config, request) => {
    const edits = collectEdits(template, config);
    if (edits.length > 0) await request("config/batchWrite", { edits });
  });
} catch (error) {
  console.error(`Could not merge Codex configuration: ${error.message}`);
  process.exitCode = 1;
}
