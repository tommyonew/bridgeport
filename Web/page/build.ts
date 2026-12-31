import { mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { stripTypeScriptTypes } from "node:module";

const web = new URL("../", import.meta.url);
const app = new URL("../../Sources/OrderPage/Resources/", import.meta.url);

/** The files of the page by their names in the app: one script file for each source file, without its types. */
export function builtPage(): Map<string, string> {
  const files = new Map<string, string>();
  for (const name of ["index.html", "page.css"]) files.set(name, read(`page/${name}`));
  for (const folder of ["bridge", "page"]) {
    for (const name of readdirSync(new URL(folder, web)).filter(isPartOfThePage).sort()) {
      files.set(`${folder}/${name.replace(/ts$/, "js")}`, script(read(`${folder}/${name}`)));
    }
  }
  return files;
}

/** Everything but this build. */
function isPartOfThePage(name: string): boolean {
  return name.endsWith(".ts") && !name.endsWith(".d.ts") && name !== "build.ts";
}

/** Node leaves spaces where the types were, so each line keeps its number. */
function script(source: string): string {
  return stripTypeScriptTypes(source).replace(/( from "\..*)\.ts"/g, '$1.js"').replace(/[ \t]+$/gm, "");
}

function read(name: string): string {
  return readFileSync(new URL(name, web), "utf8");
}

function writePage(): void {
  rmSync(app, { recursive: true, force: true });
  for (const [name, content] of builtPage()) {
    const file = new URL(name, app);
    mkdirSync(new URL(".", file), { recursive: true });
    writeFileSync(file, content);
  }
}

if (import.meta.main) writePage();
