import { readFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

const codexHome = process.env.CODEX_HOME || join(homedir(), ".codex");
const agentsPath = join(codexHome, "AGENTS.md");

let content = "";
try {
  content = readFileSync(agentsPath, "utf8");
} catch {
  process.exit(0);
}

process.stdout.write(`FOLLOW THESE RULES LETTER BY LETTER\n\n${content}`);
