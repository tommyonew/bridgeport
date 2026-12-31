import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { test } from "node:test";

test("the bridge imports only its own files, by their full names", () => {
  const folder = new URL("../../bridge/", import.meta.url);
  const files = readdirSync(folder);
  assert.equal(files.includes("bridge.ts"), true);
  for (const file of files) {
    const text = readFileSync(new URL(file, folder), "utf8");
    // The web view has no bundler that would look for a package or complete a name.
    const imports = [...text.matchAll(/(?:from|import)\s*\(?\s*["']([^"']+)["']/g)].map((match) => match[1] ?? "");
    const foreign = imports.filter((name) => !files.includes(name.replace("./", "")) || !name.startsWith("./"));
    assert.deepEqual(foreign, [], file);
  }
});
