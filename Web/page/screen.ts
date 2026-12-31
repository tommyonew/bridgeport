import type { Language, OrderType } from "../bridge/index.ts";
import type { Side } from "./form.ts";
import type { Texts } from "./texts.ts";

/** What the page shows, as plain values. The document only copies them. */
export type Screen = { language: Language; texts: Texts; opening?: OpeningScreen; form?: FormScreen };

/** Stands there until the form is open. */
export type OpeningScreen = { text: string; canTryAgain: boolean };

export type FormScreen = {
  symbol: string;
  price: string;
  priceNote: string;
  canReadPrice: boolean;
  side: Side;
  type: OrderType;
  types: OrderType[];
  quantity: FieldScreen;
  /** Only a limit order has one. */
  limitPrice?: FieldScreen;
};

/** Below a field stands how the page understood it, or what is wrong. */
export type FieldScreen = { text: string; understood: string; problem: string };
