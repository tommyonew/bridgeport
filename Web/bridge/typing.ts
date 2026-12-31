import type { Amount } from "./amount.ts";

/** What a person has typed: an amount, or the reason why it is none. */
export type TypedAmount = { amount: Amount } | { problem: "empty" | "unclear" | "not_an_amount" };

export function readTypedAmount(_text: string): TypedAmount {
  return undefined as never;
}
