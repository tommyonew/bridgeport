import { BridgeError } from "./error.ts";

type Fields = Record<string, unknown>;

/** Opens a message. The version comes before everything else that is checked. */
export function openMessage(message: unknown): Fields {
  if (!isObject(message) || message.v !== 1) throw new BridgeError("bad_version");
  return message;
}

/** The fields of an object that holds exactly these, no fewer and no more. */
export function readFields<Name extends string>(value: unknown, ...names: Name[]): Record<Name, unknown> {
  if (!isObject(value) || !holdsExactly(value, names)) throw new BridgeError("bad_body");
  return value;
}

export function readChoice<Choice extends string>(value: unknown, choices: readonly Choice[]): Choice {
  const choice = choices.find((known) => known === value);
  if (choice === undefined) throw new BridgeError("bad_body");
  return choice;
}

export function readText(value: unknown): string {
  if (typeof value !== "string") throw new BridgeError("bad_body");
  return value;
}

export function isObject(value: unknown): value is Fields {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function holdsExactly<Name extends string>(fields: Fields, names: Name[]): fields is Record<Name, unknown> {
  return Object.keys(fields).length === names.length && names.every((name) => Object.hasOwn(fields, name));
}
