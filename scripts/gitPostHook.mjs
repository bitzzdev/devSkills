import { readFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

let event;
try {
  event = JSON.parse(readFileSync(0, "utf8"));
} catch {
  process.exit(0);
}

const command = event?.tool_input?.command;
if (typeof command !== "string" || !/(^|[;&|\n])\s*git(?:\s|$)/.test(command)) {
  process.exit(0);
}

const path = join(process.env.CODEX_HOME || join(homedir(), ".codex"), "AGENTS.md");
process.stdout.write(JSON.stringify({
  hookSpecificOutput: {
    hookEventName: "PostToolUse",
    additionalContext: `A Git command just ran. Read ${path} and apply its Git rules before continuing.`,
  },
}) + "\n");
