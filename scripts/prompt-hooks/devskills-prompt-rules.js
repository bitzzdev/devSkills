import { readFile } from "node:fs/promises";
import { dirname, isAbsolute, join, relative, resolve, sep } from "node:path";
import { randomUUID } from "node:crypto";

async function readRules(directory, worktree) {
  let current = resolve(directory);
  const root = resolve(worktree || directory);
  while (true) {
    try {
      return await readFile(join(current, "AGENTS.md"), "utf8");
    } catch (error) {
      if (!["ENOENT", "ENOTDIR", "EACCES", "EISDIR"].includes(error.code)) throw error;
    }
    const fromRoot = relative(root, current);
    if (!fromRoot || isAbsolute(fromRoot) || fromRoot.split(sep)[0] === "..") break;
    current = dirname(current);
  }
  return readFile(new URL("../AGENTS.md", import.meta.url), "utf8").catch(() => "");
}

export async function DevSkillsPromptRules({ directory, worktree }) {
  return {
    "chat.message": async (_input, { message, parts }) => {
      const rules = await readRules(directory, worktree);
      if (!rules.trim()) return;
      parts.unshift({
        id: `prt_${randomUUID().replaceAll("-", "")}`,
        sessionID: message.sessionID,
        messageID: message.id,
        type: "text",
        synthetic: true,
        text: `FOLLOW THESE RULES\n\n${rules}`,
      });
    },
  };
}
