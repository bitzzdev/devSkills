import { readFileSync } from "node:fs";
import { isDeepStrictEqual } from "node:util";
import { parse, patch } from "./vendor/toml-patch/toml-patch.mjs";

const parseOptions = { integersAsBigInt: true };

function isTable(value) {
  return value !== null && typeof value === "object" &&
    (Object.getPrototypeOf(value) === Object.prototype || Object.getPrototypeOf(value) === null);
}

function mergeTables(template, local) {
  const result = { ...template };
  for (const [key, value] of Object.entries(local)) {
    if (!Object.hasOwn(template, key)) {
      Object.defineProperty(result, key, { value, enumerable: true });
    } else if (isTable(template[key]) && isTable(value)) {
      result[key] = mergeTables(template[key], value);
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
  const [templatePath, localPath] = process.argv.slice(2);
  const template = readToml(templatePath, "the repository config");
  const local = readToml(localPath, "the installed config");
  const merged = mergeTables(template.values, local.values);
  let output;
  try {
    output = isDeepStrictEqual(template.values, merged)
      ? template.source
      : patch(template.source, merged);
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
