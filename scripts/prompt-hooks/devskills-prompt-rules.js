import { execFile } from "node:child_process";
import { randomUUID } from "node:crypto";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";

const run = promisify(execFile);
const windows = process.platform === "win32";
const extension = windows ? "ps1" : "sh";
const helper = fileURLToPath(new URL(`../../agent-skills/devskills-prompt-rules.${extension}`, import.meta.url));
const globalRules = fileURLToPath(new URL("../AGENTS.md", import.meta.url));

export async function DevSkillsPromptRules({ directory }) {
  const command = windows ? "powershell.exe" : "sh";
  const args = windows ? ["-NoLogo", "-NoProfile", "-File", helper] : [helper];
  return {
    "chat.message": async (_input, { message, parts }) => {
      const result = await run(command, [...args, "plain", globalRules], {
        cwd: directory,
        encoding: "utf8",
        timeout: 12000,
        windowsHide: true,
      }).catch(() => null);
      if (!result?.stdout.trim()) return;
      parts.unshift({
        id: `prt_${randomUUID().replaceAll("-", "")}`,
        sessionID: message.sessionID,
        messageID: message.id,
        type: "text",
        synthetic: true,
        text: result.stdout,
      });
    },
  };
}
