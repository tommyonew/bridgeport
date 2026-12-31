// What the build uses of Node. There is no `@types/node`, because `typescript` is the only package.

interface ImportMeta {
  /** True in the file that Node was started with. */
  readonly main: boolean;
}

declare module "node:module" {
  export function stripTypeScriptTypes(source: string): string;
}

declare module "node:fs" {
  export function readdirSync(folder: URL, options?: { recursive: true }): string[];
  export function readFileSync(file: URL, encoding: "utf8"): string;
  export function mkdirSync(folder: URL, options: { recursive: true }): void;
  export function rmSync(folder: URL, options: { recursive: true; force: true }): void;
  export function writeFileSync(file: URL, content: string): void;
}
