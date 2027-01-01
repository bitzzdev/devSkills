#!/usr/bin/env node
// Prints only the requested installed rule files.
// Usage: node rules.mjs <context name | rule file name | all>
import { readFileSync, realpathSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

export const contexts = {
  prompt: ["AGENTS", "work", "quality"],
  edit: ["ci", "docs", "quality"],
  subagent: ["planning"],
  document: ["AGENTS", "docs", "quality"],
  git: ["git"],
  commit: ["planning", "docs", "quality"],
  push: ["git", "ci"],
  workflow: ["ci"],
  publish: ["AGENTS", "quality"],
  host: ["git", "ci"],
};

const files = ["AGENTS", "git", "planning", "work", "ci", "docs", "quality"];
const codexDir = () => process.env.CODEX_HOME || join(homedir(), ".codex");
export const rulesPath = (name) => name === "AGENTS" ?
  join(codexDir(), "AGENTS.md") : join(codexDir(), "agent-rules", `${name}.md`);

export function render(names) {
  const wanted = names.flatMap((name) => {
    if (name === "all") return files;
    if (files.includes(name)) return [name];
    if (!Object.hasOwn(contexts, name)) throw new Error(`Unknown rules context: ${name}`);
    return contexts[name];
  });
  if (!wanted.length) throw new Error("No rules context given");
  const body = [...new Set(wanted)].map((name) =>
    `<!-- ${rulesPath(name)} -->\n${readFileSync(rulesPath(name), "utf8").trimEnd()}`);
  return `FOLLOW THESE RULES LETTER BY LETTER\n\nAll other rules still apply.\n\n${body.join("\n\n")}\n`;
}

if (process.argv[1] && realpathSync(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    process.stdout.write(render(process.argv.slice(2)));
  } catch (error) {
    console.error(error.message);
    process.exitCode = 1;
  }
}
