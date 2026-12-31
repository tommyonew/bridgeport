import { BridgeError } from "./error.ts";
import { openMessage, readFields } from "./fields.ts";
import { readCoinPrice, type CoinPrice } from "./values.ts";

/** What the app tells the page without being asked. */
export type AppEvent =
  | { name: "price.changed"; body: CoinPrice }
  | { name: "app.active"; body: { active: boolean } };

export function readEvent(message: unknown): AppEvent {
  const { name } = openMessage(message);
  switch (name) {
    case "price.changed": return { name, body: readCoinPrice(readBody(message)) };
    case "app.active": return { name, body: readActive(readBody(message)) };
    default: throw new BridgeError("unknown_message");
  }
}

function readBody(message: unknown): unknown {
  return readFields(message, "v", "name", "body").body;
}

function readActive(body: unknown): { active: boolean } {
  const { active } = readFields(body, "active");
  if (typeof active !== "boolean") throw new BridgeError("bad_body");
  return { active };
}
