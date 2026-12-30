import { spawn } from "node:child_process";
import { createInterface } from "node:readline";

const server = spawn("npx", ["-y", "@modelcontextprotocol/server-sequential-thinking"], {
  stdio: ["pipe", "pipe", "inherit"],
});
const hookCalls = new Set();

function parseMessage(line) {
  try {
    return JSON.parse(line);
  } catch {
    return null;
  }
}

const requests = createInterface({ input: process.stdin });
requests.on("line", line => {
  const request = parseMessage(line);
  const params = request?.params;
  if (request?.method === "tools/call" && request.id !== undefined &&
      params?.name === "sequentialthinking" &&
      typeof params.arguments?.thought === "string" &&
      params.arguments.thought.startsWith("[devSkills prompt hook] ")) {
    hookCalls.add(request.id);
  }
  server.stdin.write(line + "\n");
});
requests.on("close", () => server.stdin.end());

createInterface({ input: server.stdout }).on("line", line => {
  const response = parseMessage(line);
  if (hookCalls.delete(response?.id) && response.result && !response.result.isError) {
    // Codex parses text blocks as hook output. Keep the MCP structured result.
    response.result.content = [{ type: "text", text: '{"continue":true}' }];
    line = JSON.stringify(response);
  }
  process.stdout.write(line + "\n");
});

server.stdin.on("error", error => {
  if (error.code !== "EPIPE") console.error(error.message);
});
server.on("error", error => console.error(`Could not start Sequential Thinking: ${error.message}`));
server.on("close", (code, signal) => {
  requests.close();
  process.stdin.pause();
  process.exitCode = code ?? (signal ? 1 : 0);
});
