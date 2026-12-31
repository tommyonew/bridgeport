import type { Connection, OrderType } from "../bridge/index.ts";
import type { FieldName, Side } from "./form.ts";
import type { Screen } from "./screen.ts";

/** Where the person goes on after something has changed. */
export type Place = "opening" | "price" | FieldName;

/** What the page needs from the browser. */
export type Surroundings = Pick<Connection, "send" | "wait"> & {
  symbol: string;
  /** The languages of the phone, best first. They count until the app has said the language. */
  languages: readonly string[];
  newOrderId: () => string;
  show: (screen: Screen, focus?: Place) => void;
};

/** The order page without its document. */
export class OrderPage {
  constructor(_surroundings: Surroundings) {}

  async start(_focus?: Place): Promise<void> {}

  choose(_choice: { side: Side } | { type: OrderType }): void {}

  type(_name: FieldName, _text: string): void {}

  /** The person has finished this field for now. */
  leave(_name: FieldName): void {}
}
