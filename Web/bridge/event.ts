import type { CoinPrice } from "./values.ts";

/** What the app tells the page without being asked. */
export type AppEvent =
  | { name: "price.changed"; body: CoinPrice }
  | { name: "app.active"; body: { active: boolean } };

export function readEvent(_message: unknown): AppEvent {
  return undefined as never;
}
