import { readdirSync, readFileSync } from "node:fs";
import type { AmountFormat } from "../../bridge/amount.ts";

/** One file of `Contract/examples`. `Contract/README.md` explains the fields. */
export type Example = {
  file: string;
  kind: "request" | "answer" | "event" | "amount";
  of?: string;
  message?: unknown;
  amount?: unknown;
  format?: AmountFormat;
  text?: string;
  error?: string;
};

const folder = new URL("../../../Contract/examples/", import.meta.url);

export function examples(kind: Example["kind"]): Example[] {
  return readdirSync(folder).sort().map(read).filter((example) => example.kind === kind);
}

function read(name: string): Example {
  const content: Omit<Example, "file"> = JSON.parse(readFileSync(new URL(name, folder), "utf8"));
  return { file: name.replace(".json", ""), ...content };
}
