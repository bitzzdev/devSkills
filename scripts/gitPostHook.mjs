#!/usr/bin/env node
import fs from "node:fs";

const rawInput = fs.readFileSync(0, "utf8");
if (!rawInput.trim()) process.exit(0);

const event = JSON.parse(rawInput);
const command = event?.tool_input?.command ?? "";

// Match 'git' as a standalone command (e.g., "git status", "cd repo && git commit")
if (/(^|[;&|]\s*)git(\s|$)/.test(command)) {
  process.stdout.write(
    JSON.stringify({
      hookSpecificOutput: {
        hookEventName: "PostToolUse",
        additionalContext:
          "A git command just ran. Read ~/.codex/AGENTS.md and make sure you are following the rules, after reading it, output 'I HAVE READ THE RULES AND FOLLIWING IT.'",
      },
    }) + "\n"
  );
}
