// Re-run after upgrading Codex or changing API-project model access.
// Model instructions and capabilities come from Codex, never from another model.
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { readFile, rename, writeFile } from "node:fs/promises";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

export function buildCatalog(bundled, apiModelIds) {
  if (!Array.isArray(bundled.models) || !bundled.models.length) {
    throw new Error("Codex returned an empty or invalid bundled catalog");
  }
  const available = new Set(apiModelIds);
  const models = bundled.models.map((model) => {
    // Keep internal helpers hidden and do not claim access absent from the API.
    const visible = model.slug.startsWith("gpt-")
      && model.supported_in_api === true
      && available.has(model.slug);
    return { ...model, visibility: visible ? "list" : "hide" };
  });
  if (!models.some((model) => model.visibility === "list")) {
    throw new Error("No bundled models matched API access; leaving catalog unchanged");
  }
  return { ...bundled, models };
}

async function writeJsonAtomic(path, text) {
  const temporary = `${path}.tmp-${process.pid}`;
  await writeFile(temporary, text, { mode: 0o600, flag: "wx" });
  await rename(temporary, path);
}

async function main() {
  const home = resolve(dirname(fileURLToPath(import.meta.url)), "..");
  // Use the installation that owns this user's CLI, not the separate Intel brew.
  const cli = process.argv[2] ?? "/opt/homebrew/bin/codex";
  const execute = (args) => execFileSync(cli, args, {
    encoding: "utf8",
    maxBuffer: 8 * 1024 * 1024,
    timeout: 30_000,
    stdio: ["ignore", "pipe", "pipe"],
  });
  const version = execute(["--version"]).trim();
  // --bundled prevents the currently configured override from feeding into itself.
  const bundled = JSON.parse(execute(["debug", "models", "--bundled"]));
  const auth = JSON.parse(await readFile(join(home, "auth.json"), "utf8"));
  if (auth.auth_mode !== "apikey" || !auth.OPENAI_API_KEY) {
    throw new Error("This refresh command requires the existing API-key sign-in");
  }
  const endpoint = "https://api.openai.com/v1/models";
  const response = await fetch(endpoint, {
    headers: { Authorization: `Bearer ${auth.OPENAI_API_KEY}` },
    redirect: "error",
    signal: AbortSignal.timeout(30_000),
  });
  if (!response.ok) {
    throw new Error(`Model-list request failed with HTTP ${response.status}; no files changed`);
  }
  const result = await response.json();
  if (!Array.isArray(result.data) || !result.data.every((model) => typeof model.id === "string")) {
    throw new Error("API returned an invalid model list; no files changed");
  }
  const catalog = buildCatalog(bundled, result.data.map((model) => model.id));
  const text = `${JSON.stringify(catalog, null, 2)}\n`;
  const provenance = {
    generated_at: new Date().toISOString(),
    cli,
    cli_version: version,
    metadata_source: "codex debug models --bundled",
    availability_source: endpoint,
    catalog_sha256: createHash("sha256").update(text).digest("hex"),
    visible_models: catalog.models.filter((model) => model.visibility === "list").map((model) => model.slug),
    note: "Visibility only; model instructions and capabilities are unchanged. Model listing is not an inference test.",
  };
  // Only replace the working catalog after both source reads and validation succeed.
  await writeJsonAtomic(join(home, "models.json"), text);
  await writeJsonAtomic(join(home, "models.provenance.json"), `${JSON.stringify(provenance, null, 2)}\n`);
  console.log(JSON.stringify(provenance, null, 2));
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch((error) => {
    console.error(error.message);
    process.exitCode = 1;
  });
}
