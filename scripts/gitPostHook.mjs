import { readFileSync } from "node:fs";
import { render } from "./rules.mjs";

let event;
try {
  event = JSON.parse(readFileSync(0, "utf8"));
} catch {
  process.exit(0);
}

const found = new Set();
if (event?.tool_name === "apply_patch") {
  found.add("edit");
} else if (typeof event?.tool_input?.command === "string") {
  // `devact run git push` is matched as `git push`.
  const command = event.tool_input.command.replace(/\bdev[Aa]ct(?:\.mjs)?["']?[ \t]+run(?:[ \t]+--(?:bg|wait|timeout=\d+))*[ \t]+/g, "; ");
  const pattern = /(?:^|[;&|\n(])\s*(git|gh|glab|codex|patch)((?:[ \t]+-[Cc][ \t]+[^\s;&|]+|[ \t]+--?[\w-]+(?:=[^\s;&|]+)?)*)(?:[ \t]+([\w-]+))?/g;
  for (const [, tool, , action = ""] of command.matchAll(pattern)) {
    if (tool === "git") {
      found.add(action === "apply" ? "edit" : action === "commit" ? "commit" : action === "push" ? "push" : "git");
    } else if (tool === "patch") {
      found.add("edit");
    } else if (tool === "codex") {
      if (action === "e" || action === "exec") found.add("subagent");
    } else if (action === "workflow" || action === "run") {
      found.add("workflow");
    } else if (["pr", "mr", "issue", "release"].includes(action)) {
      found.add("publish");
    } else {
      found.add("host");
    }
  }
}
if (/\bdev[Aa]ct(?:\.mjs)?["']?[ \t]+["']?(?:patch|rm|new|move|copy|download)(?=["' \t\n]|$)/.test(event?.tool_input?.command ?? "")) {
  found.add("edit");
}
if (!found.size) process.exit(0);

process.stdout.write(JSON.stringify({
  hookSpecificOutput: {
    hookEventName: "PostToolUse",
    additionalContext: render([...found]),
  },
}) + "\n");
