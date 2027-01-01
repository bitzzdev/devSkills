import { readFileSync } from "node:fs";
import { isDeepStrictEqual } from "node:util";
import { parse, patch } from "./vendor/toml-patch/toml-patch.mjs";

const parseOptions = { integersAsBigInt: true };

const providerModels = {
  openrouter: ["nvidia/nemotron-3.5-super-vl:free", 1000000n],
  groq: ["openai/gpt-oss-120b", 131072n],
  "nvidia-nim": ["devskills-nim", 131072n],
  cloudflare: ["devskills-workers-ai", 131072n],
};

function supportsProvider(template, provider) {
  return typeof provider === "string" && Object.hasOwn(providerModels, provider) &&
    Object.hasOwn(template.model_providers ?? {}, provider);
}

function isTable(value) {
  return value !== null && typeof value === "object" && Object.getPrototypeOf(value) === null;
}

function mergeTables(template, local) {
  const result = Object.assign(Object.create(null), template);
  for (const [key, value] of Object.entries(local)) {
    if (!Object.hasOwn(template, key)) {
      result[key] = value;
    } else if (isTable(template[key]) && isTable(value)) {
      result[key] = mergeTables(template[key], value);
    }
  }
  return result;
}

// Used when no snapshot exists: entries that earlier releases installed.
const legacy = `[mcp_servers.sequential-thinking]
command = "sh"
args = ["-c", 'exec node "\${CODEX_HOME:-$HOME/.codex}/scripts/sequentialThinking.mjs"']
`;

// Drops keys that the previous template installed and the new one no longer has.
function prune(local, previous, template) {
  const result = Object.assign(Object.create(null), local);
  for (const [key, value] of Object.entries(local)) {
    if (!Object.hasOwn(previous, key)) continue;
    const kept = Object.hasOwn(template, key);
    if (isTable(value) && isTable(previous[key])) {
      const next = kept && isTable(template[key]) ? template[key] : Object.create(null);
      result[key] = prune(value, previous[key], next);
      if (!kept && Object.keys(result[key]).length === 0) delete result[key];
    } else if (!kept) {
      delete result[key];
    }
  }
  return result;
}

function readToml(path, label) {
  try {
    const source = readFileSync(path, "utf8");
    return { source, values: parse(source, parseOptions) };
  } catch {
    throw new Error(`Could not read ${label} as TOML: ${path}`);
  }
}

try {
  const [templatePath, localPath, previousPath, requestedProvider] = process.argv.slice(2);
  const template = readToml(templatePath, "the repository config");
  const local = readToml(localPath, "the installed config");
  const previous = previousPath
    ? readToml(previousPath, "the previous template").values
    : parse(legacy, parseOptions);
  const defaults = Object.assign(Object.create(null), template.values);
  const credentialOverrides = ["http_headers", "env_http_headers", "experimental_bearer_token"];
  for (const [id, definition] of Object.entries(defaults.model_providers ?? {})) {
    const installed = local.values.model_providers?.[id];
    if (isTable(installed) && installed.base_url !== definition.base_url &&
        credentialOverrides.some(key => Object.hasOwn(installed, key))) {
      throw new Error(`Provider ${id} has local credential overrides for a different endpoint. Review those settings before installing.`);
    }
  }
  if (requestedProvider && requestedProvider !== defaults.model_provider &&
      !supportsProvider(defaults, requestedProvider)) {
    throw new Error("Unknown provider. Choose kilo, openrouter, groq, nvidia-nim, or cloudflare.");
  }
  const provider = requestedProvider || local.values.model_provider;
  if (supportsProvider(defaults, provider)) {
    defaults.model_provider = provider;
    [defaults.model, defaults.model_context_window] = providerModels[provider];
  }
  const merged = mergeTables(defaults, prune(local.values, previous, defaults));
  let output;
  try {
    output = isDeepStrictEqual(template.values, merged)
      ? template.source
      : patch(template.source, merged, { minimumDecimals: 1, inlineTableStart: 99 });
    if (!isDeepStrictEqual(parse(output, parseOptions), merged)) {
      throw new Error("TOML values changed while writing");
    }
  } catch {
    throw new Error("Could not write the merged TOML without changing settings");
  }
  process.stdout.write(output);
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
