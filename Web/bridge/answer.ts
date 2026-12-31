import type { Amount, AmountFormat } from "./amount.ts";
import type { ErrorName } from "./error.ts";
import type { CoinPrice, Language, OrderType } from "./values.ts";

/** What the page needs to know before it can show its form. */
export type Session = {
  language: Language;
  format: AmountFormat;
  orderTypes: OrderType[];
  price: Amount;
};

/** What the person did on the native sheet. */
export type Review = { result: "confirmed"; total: Amount } | { result: "cancelled" };

/** What the app answers to each request that it accepts. */
export type AnswerBodies = {
  "session.start": Session;
  "price.read": CoinPrice;
  "order.review": Review;
  "page.close": Record<string, never>;
};

export type Answer<Name extends keyof AnswerBodies> =
  | { ok: true; body: AnswerBodies[Name] }
  | { ok: false; error: ErrorName };

export function readAnswer<Name extends keyof AnswerBodies>(_name: Name, _message: unknown): Answer<Name> {
  return undefined as never;
}
