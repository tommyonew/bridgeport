// The few functions of Node that the tests use. There is no `@types/node`, because `typescript` is the only package.

declare module "node:test" {
  type TestContext = { test(name: string, run: () => void): Promise<void> };
  export function test(name: string, run: (context: TestContext) => void | Promise<void>): void;
}

declare module "node:assert/strict" {
  const assert: {
    equal(actual: unknown, expected: unknown, message?: string): void;
    deepEqual(actual: unknown, expected: unknown, message?: string): void;
    throws(run: () => unknown, expected: object, message?: string): void;
    rejects(promise: Promise<unknown>, expected: object, message?: string): Promise<void>;
  };
  export default assert;
}

declare module "node:fs" {
  export function readdirSync(folder: URL): string[];
  export function readFileSync(file: URL, encoding: "utf8"): string;
}

declare module "node:timers/promises" {
  /** Comes back when every promise that is ready has been served. It waits for no time. */
  export function setImmediate(): Promise<void>;
}
